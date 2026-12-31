# Optional log immutability. Off by default: Object Lock cannot be turned off
# once enabled on a bucket.

variable "object_lock_days" {
  description = "Governance-mode retention for new log objects (0 = disabled)"
  type        = number
  default     = 0
}

resource "aws_s3_bucket_object_lock_configuration" "trail" {
  count      = var.object_lock_days > 0 ? 1 : 0
  provider   = aws.security
  bucket     = aws_s3_bucket.trail.id
  depends_on = [aws_s3_bucket_versioning.trail]

  rule {
    default_retention {
      mode = "GOVERNANCE"
      days = var.object_lock_days
    }
  }
}
