resource "aws_s3_bucket" "student_data" {
  bucket = "my-insecure-student-data-bucket-2026"

  tags = {
    Name = "Student Data Bucket"
  }
}
resource "aws_s3_bucket_public_access_block" "student_data" {
  bucket = aws_s3_bucket.student_data.id

  block_public_acls       = false
  block_public_policy     = false
  ignore_public_acls      = false
  restrict_public_buckets = false
}