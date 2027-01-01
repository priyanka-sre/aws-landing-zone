terraform {
  required_version = ">= 1.10"
  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }

  # Values come from backend.hcl: terraform init -backend-config=backend.hcl
  backend "s3" {}
}

provider "aws" {
  region = var.region

  # Stops Terraform if the credentials belong to a different account.
  allowed_account_ids = [var.account_id]
}

locals {
  environment = "management"
  trail_name  = "organization-trail"
}

module "organization" {
  source          = "../../modules/organization"
  accounts        = var.accounts
  allowed_regions = var.allowed_regions
}

module "logging" {
  source          = "../../modules/logging"
  bucket_name     = var.log_bucket_name
  account_id      = var.account_id
  organization_id = module.organization.organization_id
  region          = var.region
  trail_name      = local.trail_name
}

module "security" {
  source          = "../../modules/security"
  environment     = local.environment
  account_id      = var.account_id
  trail_name      = local.trail_name
  log_bucket_name = module.logging.bucket_name
}

module "account_baseline" {
  source      = "../../modules/account-baseline"
  environment = local.environment
}

module "networking" {
  source          = "../../modules/networking"
  environment     = local.environment
  vpc_cidr        = "10.0.0.0/16"
  public_subnets  = ["10.0.1.0/24", "10.0.2.0/24"]
  private_subnets = ["10.0.10.0/24", "10.0.20.0/24"]
}
