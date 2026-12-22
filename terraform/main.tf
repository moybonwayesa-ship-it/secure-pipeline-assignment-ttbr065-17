
provider "aws" {
  region = "us-east-1"
}

provider "aws" {
  alias  = "replica"
  region = "us-west-2"
}

# PRIMARY S3 BUCKET
resource "aws_s3_bucket" "student_data" {
  bucket = "my-insecure-student-data-bucket-2026"

  tags = {
    Name = "Student Data Bucket"
  }
}

# PRIMARY BUCKET PUBLIC ACCESS BLOCK
resource "aws_s3_bucket_public_access_block" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# PRIMARY BUCKET VERSIONING
resource "aws_s3_bucket_versioning" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  versioning_configuration {
    status = "Enabled"
  }
}

# PRIMARY BUCKET ENCRYPTION
resource "aws_s3_bucket_server_side_encryption_configuration" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

# PRIMARY BUCKET LIFECYCLE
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

# PRIMARY BUCKET LOGGING
resource "aws_s3_bucket_logging" "student_data" {
  bucket        = aws_s3_bucket.student_data.id
  target_bucket = aws_s3_bucket.student_data.id
  target_prefix = "logs/"
}

# PRIMARY BUCKET NOTIFICATION
resource "aws_s3_bucket_notification" "student_data" {
  bucket = aws_s3_bucket.student_data.id
}

# REPLICA BUCKET
resource "aws_s3_bucket" "replica" {
  provider = aws.replica
  bucket   = "my-student-data-replica-2026-ttbr06517"

  tags = {
    Name = "Student Data Replica"
  }
}

# REPLICA PUBLIC ACCESS BLOCK
resource "aws_s3_bucket_public_access_block" "replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# REPLICA VERSIONING
resource "aws_s3_bucket_versioning" "replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica.id

  versioning_configuration {
    status = "Enabled"
  }
}

# REPLICA ENCRYPTION
resource "aws_s3_bucket_server_side_encryption_configuration" "replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

# REPLICA LIFECYCLE
resource "aws_s3_bucket_lifecycle_configuration" "replica" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica.id

  rule {
    id     = "replica-cleanup"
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

# REPLICA LOG DESTINATION BUCKET
resource "aws_s3_bucket" "replica_logs" {
  provider = aws.replica
  bucket   = "student-data-replica-logs-ttbr06517"

  # Dedicated log archive: it does not log to itself.
  #checkov:skip=CKV_AWS_18: Dedicated log destination cannot log to itself.
  #checkov:skip=CKV2_AWS_62: Log archive does not require event notifications.

  tags = {
    Name = "Student Data Replica Logs"
  }
}

resource "aws_s3_bucket_public_access_block" "replica_logs" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica_logs.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_server_side_encryption_configuration" "replica_logs" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica_logs.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "aws:kms"
    }
  }
}

resource "aws_s3_bucket_lifecycle_configuration" "replica_logs" {
  provider = aws.replica
  bucket   = aws_s3_bucket.replica_logs.id

  rule {
    id     = "logs-cleanup"
    status = "Enabled"

    filter {}

    expiration {
      days = 365
    }
  }
}

# REPLICA BUCKET ACCESS LOGGING
resource "aws_s3_bucket_logging" "replica" {
  provider      = aws.replica
  bucket        = aws_s3_bucket.replica.id
  target_bucket = aws_s3_bucket.replica_logs.id
  target_prefix = "replica-logs/"
}

# IAM REPLICATION ROLE
resource "aws_iam_role" "replication" {
  name = "student-data-replication-role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "s3.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

# IAM REPLICATION PERMISSIONS
resource "aws_iam_role_policy" "replication" {
  name = "student-data-replication-policy"
  role = aws_iam_role.replication.id

  policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Action = [
          "s3:GetReplicationConfiguration",
          "s3:ListBucket"
        ]
        Resource = aws_s3_bucket.student_data.arn
      },
      {
        Effect = "Allow"
        Action = [
          "s3:GetObjectVersionForReplication",
          "s3:GetObjectVersionAcl",
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Resource = "${aws_s3_bucket.student_data.arn}/*"
      },
      {
        Effect = "Allow"
        Action = [
          "s3:ReplicateObject",
          "s3:ReplicateDelete"
        ]
        Resource = "${aws_s3_bucket.replica.arn}/*"
      }
    ]
  })
}

# CROSS-REGION REPLICATION
resource "aws_s3_bucket_replication_configuration" "student_data" {
  bucket = aws_s3_bucket.student_data.id
  role   = aws_iam_role.replication.arn

  depends_on = [
    aws_s3_bucket_versioning.student_data,
    aws_s3_bucket_versioning.replica,
    aws_iam_role_policy.replication
  ]

  rule {
    id     = "replicate-student-data"
    status = "Enabled"

    filter {}

    destination {
      bucket        = aws_s3_bucket.replica.arn
      storage_class = "STANDARD"
    }
  }
}
