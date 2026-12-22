resource "aws_s3_bucket" "student_data" {
  bucket = "my-insecure-student-data-bucket-2026"

  tags = {
    Name = "Student Data Bucket"
  }
}

resource "aws_s3_bucket_public_access_block" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  rule {
    id     = "delete-old-files"
    status = "Enabled"

    filter {}

    expiration {
      days = 365
    }

    abort_incomplete_multipart_upload {
      days_after_initiation = 7
    }
  }
}
resource "aws_s3_bucket_logging" "student_data" {
  bucket        = aws_s3_bucket.student_data.id
  target_bucket = aws_s3_bucket.student_data.id
  target_prefix = "logs/"
}

resource "aws_s3_bucket_notification" "student_data" {
  bucket = aws_s3_bucket.student_data.id
}