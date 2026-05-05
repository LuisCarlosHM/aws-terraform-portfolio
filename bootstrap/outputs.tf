output "state_buckets" {
  description = "S3 buckets created for Terraform remote state"
  value       = { for k, v in aws_s3_bucket.tfstate : k => v.bucket }
}

output "lock_table" {
  description = "DynamoDB table name for state locking"
  value       = aws_dynamodb_table.tfstate_lock.name
}
