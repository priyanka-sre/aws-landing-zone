# ─── GUARDDUTY ───────────────────────────────────────────────
resource "aws_guardduty_detector" "main" {
  #checkov:skip=CKV2_AWS_3:Covers the management account only, as listed in the README limits
  enable = true

  tags = {
    Name        = "${var.environment}-guardduty"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_guardduty_detector_feature" "main" {
  for_each    = toset(["S3_DATA_EVENTS", "EBS_MALWARE_PROTECTION"])
  detector_id = aws_guardduty_detector.main.id
  name        = each.value
  status      = "ENABLED"
}

# ─── CLOUDTRAIL ──────────────────────────────────────────────
# Records API activity in every account of the organization
resource "aws_cloudtrail" "main" {
  #checkov:skip=CKV_AWS_35:Encrypted with SSE-S3; a customer KMS key is listed in the README limits
  #checkov:skip=CKV_AWS_252:No SNS consumer for log delivery
  #checkov:skip=CKV2_AWS_10:CloudWatch Logs delivery is listed in the README limits
  name                          = var.trail_name
  s3_bucket_name                = var.log_bucket_name
  s3_key_prefix                 = "cloudtrail"
  include_global_service_events = true
  is_multi_region_trail         = true
  is_organization_trail         = true
  enable_log_file_validation    = true

  event_selector {
    read_write_type           = "All"
    include_management_events = true
  }

  tags = {
    Name        = var.trail_name
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

# ─── AWS CONFIG ──────────────────────────────────────────────
resource "aws_iam_role" "config" {
  name = "${var.environment}-config-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Action = "sts:AssumeRole"
      Effect = "Allow"
      Principal = {
        Service = "config.amazonaws.com"
      }
    }]
  })

  tags = {
    Name        = "${var.environment}-config-role"
    Environment = var.environment
    ManagedBy   = "terraform"
  }
}

resource "aws_iam_role_policy_attachment" "config" {
  role       = aws_iam_role.config.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWS_ConfigRole"
}

# The managed policy does not include the log bucket, so Config needs this to deliver.
resource "aws_iam_role_policy" "config_delivery" {
  name = "write-to-log-bucket"
  role = aws_iam_role.config.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect    = "Allow"
        Action    = "s3:PutObject"
        Resource  = "arn:aws:s3:::${var.log_bucket_name}/config/AWSLogs/${var.account_id}/*"
        Condition = { StringEquals = { "s3:x-amz-acl" = "bucket-owner-full-control" } }
      },
      {
        Effect   = "Allow"
        Action   = "s3:GetBucketAcl"
        Resource = "arn:aws:s3:::${var.log_bucket_name}"
      },
    ]
  })
}

resource "aws_config_configuration_recorder" "main" {
  name     = "${var.environment}-config-recorder"
  role_arn = aws_iam_role.config.arn

  recording_group {
    all_supported                 = true
    include_global_resource_types = true
  }
}

resource "aws_config_delivery_channel" "main" {
  name           = "${var.environment}-config-channel"
  s3_bucket_name = var.log_bucket_name
  s3_key_prefix  = "config"

  depends_on = [aws_config_configuration_recorder.main, aws_iam_role_policy.config_delivery]
}

resource "aws_config_configuration_recorder_status" "main" {
  name       = aws_config_configuration_recorder.main.name
  is_enabled = true

  depends_on = [aws_config_delivery_channel.main]
}

# ─── CONFIG RULES ─────────────────────────────────────────────
resource "aws_config_config_rule" "root_mfa" {
  name        = "root-account-mfa-enabled"
  description = "Checks root account has MFA enabled"

  source {
    owner             = "AWS"
    source_identifier = "ROOT_ACCOUNT_MFA_ENABLED"
  }

  depends_on = [aws_config_configuration_recorder_status.main]
}

resource "aws_config_config_rule" "s3_public_read" {
  name        = "s3-bucket-public-read-prohibited"
  description = "Checks no S3 bucket allows public read"

  source {
    owner             = "AWS"
    source_identifier = "S3_BUCKET_PUBLIC_READ_PROHIBITED"
  }

  depends_on = [aws_config_configuration_recorder_status.main]
}

resource "aws_config_config_rule" "encrypted_volumes" {
  name        = "encrypted-volumes"
  description = "Checks all EBS volumes are encrypted"

  source {
    owner             = "AWS"
    source_identifier = "ENCRYPTED_VOLUMES"
  }

  depends_on = [aws_config_configuration_recorder_status.main]
}
