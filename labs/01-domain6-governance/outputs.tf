output "trail_arn" {
  value = aws_cloudtrail.org.arn
}

output "log_bucket" {
  value = aws_s3_bucket.trail.id
}

output "kms_key_arn" {
  value = aws_kms_key.trail.arn
}
