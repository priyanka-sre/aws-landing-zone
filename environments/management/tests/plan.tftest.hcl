mock_provider "aws" {
  mock_resource "aws_organizations_organization" {
    defaults = {
      id    = "o-example123"
      roots = [{ id = "r-test", arn = "arn:aws:organizations::111122223333:root/o-example123/r-test", name = "Root", policy_types = [] }]
    }
  }
  mock_resource "aws_organizations_organizational_unit" {
    defaults = { id = "ou-test-11111111" }
  }
  mock_resource "aws_iam_role" {
    defaults = { arn = "arn:aws:iam::111122223333:role/test" }
  }
  mock_data "aws_availability_zones" {
    defaults = { names = ["eu-west-1a", "eu-west-1b", "eu-west-1c"] }
  }
}

variables {
  account_id      = "111122223333"
  log_bucket_name = "test-logs"
}

run "the_modules_fit_together" {
  # The mock provider creates nothing.
  command = apply

  variables {
    accounts = { dev = { email = "dev@example.com", ou = "Workloads" } }
  }

  assert {
    condition     = output.log_bucket == "test-logs"
    error_message = "Logs must go to the log bucket."
  }

  assert {
    condition     = keys(output.account_ids) == ["dev"]
    error_message = "The requested member account is missing."
  }

  assert {
    condition     = output.organization_id == "o-example123"
    error_message = "The organization ID should be passed through."
  }
}

run "a_malformed_account_id_is_rejected" {
  command = plan

  variables {
    account_id = "12345"
  }

  expect_failures = [var.account_id]
}
