variable "environment" {
  description = "Environment name"
  type        = string
  default     = "management"
}

variable "account_id" {
  description = "AWS Account ID"
  type        = string
}

variable "trail_name" {
  description = "Name of the organization trail"
  type        = string
}

variable "log_bucket_name" {
  description = "Bucket for CloudTrail and Config logs"
  type        = string
}
