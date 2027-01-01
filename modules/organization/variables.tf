variable "organizational_units" {
  description = "Names of the OUs to create under the organization root"
  type        = set(string)
  default     = ["Security", "Workloads", "Sandbox"]
}

variable "accounts" {
  description = "Member accounts to create, by name. Each needs an email address that no other AWS account uses."
  type = map(object({
    email = string
    ou    = string
  }))
  default = {}

  validation {
    condition     = alltrue([for a in var.accounts : contains(var.organizational_units, a.ou)])
    error_message = "Each account's ou must be one of organizational_units."
  }

  validation {
    condition     = length(distinct([for a in var.accounts : lower(a.email)])) == length(var.accounts)
    error_message = "Each account needs its own email address."
  }
}

variable "allowed_regions" {
  description = "Regions that member accounts can use"
  type        = list(string)
  default     = ["eu-west-1"]

  validation {
    condition     = length(var.allowed_regions) > 0
    error_message = "Allow at least one region, or member accounts can do almost nothing."
  }
}
