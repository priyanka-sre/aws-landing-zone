variable "region" {
  description = "Home region"
  type        = string
  default     = "eu-west-1"
}

variable "account_id" {
  description = "ID of the management account"
  type        = string

  validation {
    condition     = can(regex("^[0-9]{12}$", var.account_id))
    error_message = "An AWS account ID has 12 digits."
  }
}

variable "log_bucket_name" {
  description = "Globally unique name for the audit log bucket"
  type        = string
}

variable "allowed_regions" {
  description = "Regions that member accounts can use"
  type        = list(string)
  default     = ["eu-west-1"]
}

variable "accounts" {
  description = "Member accounts to create, by name"
  type = map(object({
    email = string
    ou    = string
  }))
  default = {}
}
