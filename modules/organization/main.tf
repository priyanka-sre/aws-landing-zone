# The AWS organization, its organizational units (OUs), optional accounts and guardrails.
resource "aws_organizations_organization" "this" {
  feature_set                   = "ALL"
  enabled_policy_types          = ["SERVICE_CONTROL_POLICY"]
  aws_service_access_principals = ["cloudtrail.amazonaws.com"]

  lifecycle {
    prevent_destroy = true
  }
}

resource "aws_organizations_organizational_unit" "this" {
  for_each  = var.organizational_units
  name      = each.value
  parent_id = aws_organizations_organization.this.roots[0].id
}

resource "aws_organizations_account" "this" {
  for_each  = var.accounts
  name      = each.key
  email     = each.value.email
  parent_id = aws_organizations_organizational_unit.this[each.value.ou].id

  # Removing an account from this code must not close it.
  close_on_deletion = false

  lifecycle {
    prevent_destroy = true
  }
}

# Service control policies (SCPs) limit what anyone in a member account can do, including
# its administrators. They never apply to the management account.
locals {
  # Only calls made through these global services are exempt from the region limit.
  global_actions = [
    "account:*", "budgets:*", "ce:*", "cloudfront:*", "globalaccelerator:*", "health:*",
    "iam:*", "organizations:*", "route53:*", "route53domains:*", "sts:*", "support:*",
    "trustedadvisor:*", "waf:*", "wafv2:*",
  ]

  guardrails = {
    protect-audit = {
      description = "Nobody can leave the organization or switch off auditing"
      statements = [{
        Sid    = "ProtectAudit"
        Effect = "Deny"
        Action = [
          "organizations:LeaveOrganization",
          "cloudtrail:DeleteTrail", "cloudtrail:PutEventSelectors",
          "cloudtrail:StopLogging", "cloudtrail:UpdateTrail",
          "config:DeleteConfigurationRecorder", "config:DeleteDeliveryChannel",
          "config:StopConfigurationRecorder",
          "guardduty:DeleteDetector", "guardduty:UpdateDetector",
        ]
        Resource = "*"
      }]
    }
    deny-root-user = {
      description = "The root user of a member account cannot be used for daily work"
      statements = [{
        Sid       = "DenyRootUser"
        Effect    = "Deny"
        Action    = "*"
        Resource  = "*"
        Condition = { ArnLike = { "aws:PrincipalArn" = "arn:aws:iam::*:root" } }
      }]
    }
    allowed-regions = {
      description = "Resources can be created only in the allowed regions"
      statements = [{
        Sid       = "AllowedRegions"
        Effect    = "Deny"
        NotAction = local.global_actions
        Resource  = "*"
        Condition = { StringNotEquals = { "aws:RequestedRegion" = var.allowed_regions } }
      }]
    }
  }

  # Attached to each OU, not to the root, so a new guardrail can be tried on one OU first.
  attachments = {
    for pair in setproduct(keys(local.guardrails), var.organizational_units) :
    "${pair[0]}/${pair[1]}" => { guardrail = pair[0], ou = pair[1] }
  }
}

resource "aws_organizations_policy" "guardrail" {
  for_each    = local.guardrails
  name        = each.key
  description = each.value.description
  type        = "SERVICE_CONTROL_POLICY"
  content = jsonencode({
    Version   = "2012-10-17"
    Statement = each.value.statements
  })

  depends_on = [aws_organizations_organization.this]
}

resource "aws_organizations_policy_attachment" "guardrail" {
  for_each  = local.attachments
  policy_id = aws_organizations_policy.guardrail[each.value.guardrail].id
  target_id = aws_organizations_organizational_unit.this[each.value.ou].id
}
