mock_provider "aws" {
  mock_resource "aws_organizations_organization" {
    defaults = {
      id    = "o-example123"
      roots = [{ id = "r-test", arn = "arn:aws:organizations::111122223333:root/o-example123/r-test", name = "Root", policy_types = [] }]
    }
  }
}

run "every_ou_gets_every_guardrail" {
  # The mock provider creates nothing.
  command = apply

  assert {
    condition     = length(aws_organizations_policy_attachment.guardrail) == 9
    error_message = "Three guardrails on three OUs should make nine attachments."
  }

  assert {
    condition     = alltrue([for p in aws_organizations_policy.guardrail : length(p.content) <= 5120])
    error_message = "AWS rejects an SCP longer than 5120 characters."
  }

  assert {
    condition = alltrue([
      for p in aws_organizations_policy.guardrail :
      alltrue([for s in jsondecode(p.content).Statement : s.Effect == "Deny"])
    ])
    error_message = "Guardrails only take permissions away."
  }

  assert {
    condition     = length(aws_organizations_account.this) == 0
    error_message = "No account is created unless it is asked for."
  }
}

run "region_limit_follows_the_variable" {
  command = plan

  variables {
    allowed_regions = ["eu-west-1", "eu-central-1"]
  }

  assert {
    condition = (
      jsondecode(aws_organizations_policy.guardrail["allowed-regions"].content).Statement[0].Condition.StringNotEquals["aws:RequestedRegion"]
      == ["eu-west-1", "eu-central-1"]
    )
    error_message = "The region guardrail must use allowed_regions."
  }
}

run "account_in_unknown_ou_is_rejected" {
  command = plan

  variables {
    accounts = { dev = { email = "dev@example.com", ou = "Typo" } }
  }

  expect_failures = [var.accounts]
}

run "shared_email_is_rejected" {
  command = plan

  variables {
    accounts = {
      dev  = { email = "aws@example.com", ou = "Workloads" }
      prod = { email = "AWS@example.com", ou = "Workloads" }
    }
  }

  expect_failures = [var.accounts]
}
