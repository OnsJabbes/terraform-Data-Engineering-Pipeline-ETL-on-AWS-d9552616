output "random_suffix" {
  value = random_string.suffix.result
}

output "aws_region" {
  value = data.aws_region.current.name
}

output "scripts_bucket_name" {
  value = aws_s3_bucket.scripts.id
}

output "scripts_bucket_arn" {
  value = aws_s3_bucket.scripts.arn
}

output "data_bucket_name" {
  value = aws_s3_bucket.data.id
}

output "data_bucket_arn" {
  value = aws_s3_bucket.data.arn
}

output "glue_test_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_test_script.key}"
}

output "glue_job1_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job1_script.key}"
}

output "glue_job2_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job2_script.key}"
}

output "glue_job3_script_s3_uri" {
  value = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job3_script.key}"
}

output "glue_job1_name" {
  value = aws_glue_job.job1.id
}

output "glue_job2_name" {
  value = aws_glue_job.job2.id
}

output "glue_job3_name" {
  value = aws_glue_job.job3.id
}

output "glue_job1_arn" {
  value = aws_glue_job.job1.arn
}

output "glue_job2_arn" {
  value = aws_glue_job.job2.arn
}

output "glue_job3_arn" {
  value = aws_glue_job.job3.arn
}

output "glue_role_name" {
  value = aws_iam_role.glue.name
}

output "glue_role_arn" {
  value = aws_iam_role.glue.arn
}

output "glue_connection_name" {
  value = aws_glue_connection.postgres.id
}

output "glue_connection_arn" {
  value = aws_glue_connection.postgres.arn
}

output "rds_address" {
  value = aws_db_instance.postgres.address
}

output "rds_endpoint" {
  value = aws_db_instance.postgres.endpoint
}

output "rds_port" {
  value = aws_db_instance.postgres.port
}

output "rds_username" {
  value = aws_db_instance.postgres.username
}

output "rds_db_name" {
  value = aws_db_instance.postgres.db_name
}

output "rds_instance_arn" {
  value = aws_db_instance.postgres.arn
}

output "rds_master_user_secret_arn" {
  value     = try(aws_db_instance.postgres.master_user_secret[0].secret_arn, null)
  sensitive = true
}

output "db_password" {
  value     = var.db_password
  sensitive = true
}
