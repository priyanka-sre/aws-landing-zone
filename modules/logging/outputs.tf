output "bucket_name" {
  description = "Log bucket name, known only after its policy is in place"
  value       = aws_s3_bucket_policy.logs.bucket
}
