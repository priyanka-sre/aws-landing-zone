variable "bucket_name" {
  description = "Globally unique name for the log bucket"
  type        = string
}

variable "account_id" {
  description = "ID of the management account"
  type        = string
}

variable "organization_id" {
  description = "ID of the AWS organization"
  type        = string
}

variable "region" {
  description = "Home region of the trail"
  type        = string
}

variable "trail_name" {
  description = "Name of the only trail allowed to write to the bucket"
  type        = string
}

variable "retention_days" {
  description = "Days to keep logs"
  type        = number
  default     = 365
}
