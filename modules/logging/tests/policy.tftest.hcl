mock_provider "aws" {}

variables {
  bucket_name     = "test-logs"
  account_id      = "111122223333"
  organization_id = "o-example123"
  region          = "eu-west-1"
  trail_name      = "test-trail"
}

run "only_this_trail_can_write_cloudtrail_logs" {
  command = plan

  assert {
    condition = alltrue([
      for s in jsondecode(aws_s3_bucket_policy.logs.policy).Statement :
      s.Condition.StringEquals["aws:SourceArn"] == "arn:aws:cloudtrail:eu-west-1:111122223333:trail/test-trail"
      if startswith(s.Sid, "CloudTrail")
    ])
    error_message = "CloudTrail statements must be limited to this trail."
  }

  assert {
    condition = anytrue([
      for s in jsondecode(aws_s3_bucket_policy.logs.policy).Statement :
      contains(flatten([s.Resource]), "arn:aws:s3:::test-logs/cloudtrail/AWSLogs/o-example123/*")
    ])
    error_message = "Member account logs are stored under the organization ID, so it must be allowed."
  }
}
