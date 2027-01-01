output "bucket_name" {
  description = "Log bucket name"
  value       = aws_s3_bucket.logs.bucket

  # CloudTrail refuses a bucket it cannot write to yet.
  depends_on = [aws_s3_bucket_policy.logs]
}
