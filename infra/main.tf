
# ─────────────────────────────────────────────────────────────────────────────
# Remote backend — state stored in S3, locking via DynamoDB
# (Provisioned by the bootstrap/ folder)
# ─────────────────────────────────────────────────────────────────────────────
terraform {
  backend "s3" {
    bucket         = "tfstate-data-engineering-pipeline-etl-on-aws-9284vk16"
    key            = "infra/terraform.tfstate"
    region         = "us-east-1"
    dynamodb_table = "tflock-data-engineering-pipeline-etl-on-aws-9284vk16"
    encrypt        = true
  }
}

terraform {
  required_version = ">= 1.5.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.0"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.6"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

data "aws_region" "current" {}

data "aws_vpc" "default" {
  default = true
}

data "aws_subnets" "default" {
  filter {
    name   = "vpc-id"
    values = [data.aws_vpc.default.id]
  }
}

data "aws_subnet" "default_a" {
  id = data.aws_subnets.default.ids[0]
}

data "aws_subnet" "default_b" {
  id = data.aws_subnets.default.ids[1]
}

resource "random_string" "suffix" {
  length  = 17
  upper   = false
  special = false
}

locals {
  glue_scripts_bucket_name = "glue-scripts-${random_string.suffix.result}"
  glue_data_bucket_name    = "glue-data-${random_string.suffix.result}"
  glue_test_script_key     = "test/glue_test_script.py"
  glue_job1_key            = "jobs/glue_job_1.py"
  glue_job2_key            = "jobs/glue_job_2.py"
  glue_job3_key            = "jobs/glue_job_3.py"
  db_name                  = "gluepg"
  db_username              = "postgresadmin"
  db_password              = var.db_password
  db_port                  = 5432
}

resource "aws_s3_bucket" "scripts" {
  bucket = local.glue_scripts_bucket_name
}

resource "aws_s3_bucket" "data" {
  bucket = local.glue_data_bucket_name
}

resource "aws_s3_bucket_public_access_block" "scripts" {
  bucket                  = aws_s3_bucket.scripts.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_public_access_block" "data" {
  bucket                  = aws_s3_bucket.data.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "local_file" "glue_test_script" {
  filename = "${path.module}/glue_test_script.py"
  content  = <<EOF
print("Hello from TEST script")
EOF
}

data "archive_file" "glue_test_script_zip" {
  type        = "zip"
  source_file = local_file.glue_test_script.filename
  output_path = "${path.module}/glue_test_script.zip"
}

resource "aws_s3_object" "glue_test_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_test_script_key
  source       = data.archive_file.glue_test_script_zip.output_path
  etag         = data.archive_file.glue_test_script_zip.output_md5
  content_type = "application/zip"
}

resource "local_file" "glue_job1_script" {
  filename = "${path.module}/glue_job_1.py"
  content  = <<EOF
import sys
print("Glue Job 1 TEST script")
EOF
}

data "archive_file" "glue_job1_zip" {
  type        = "zip"
  source_file = local_file.glue_job1_script.filename
  output_path = "${path.module}/glue_job_1.zip"
}

resource "aws_s3_object" "glue_job1_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_job1_key
  source       = data.archive_file.glue_job1_zip.output_path
  etag         = data.archive_file.glue_job1_zip.output_md5
  content_type = "application/zip"
}

resource "local_file" "glue_job2_script" {
  filename = "${path.module}/glue_job_2.py"
  content  = <<EOF
import sys
print("Glue Job 2 TEST script")
EOF
}

data "archive_file" "glue_job2_zip" {
  type        = "zip"
  source_file = local_file.glue_job2_script.filename
  output_path = "${path.module}/glue_job_2.zip"
}

resource "aws_s3_object" "glue_job2_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_job2_key
  source       = data.archive_file.glue_job2_zip.output_path
  etag         = data.archive_file.glue_job2_zip.output_md5
  content_type = "application/zip"
}

resource "local_file" "glue_job3_script" {
  filename = "${path.module}/glue_job_3.py"
  content  = <<EOF
import sys
print("Glue Job 3 TEST script")
EOF
}

data "archive_file" "glue_job3_zip" {
  type        = "zip"
  source_file = local_file.glue_job3_script.filename
  output_path = "${path.module}/glue_job_3.zip"
}

resource "aws_s3_object" "glue_job3_script" {
  bucket       = aws_s3_bucket.scripts.id
  key          = local.glue_job3_key
  source       = data.archive_file.glue_job3_zip.output_path
  etag         = data.archive_file.glue_job3_zip.output_md5
  content_type = "application/zip"
}

resource "aws_security_group" "rds" {
  name        = "rds-postgres-${random_string.suffix.result}"
  description = "Open PostgreSQL access for Glue testing"
  vpc_id      = data.aws_vpc.default.id

  ingress {
    from_port   = local.db_port
    to_port     = local.db_port
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }
}

resource "aws_db_subnet_group" "rds" {
  name       = "rds-subnet-group-${random_string.suffix.result}"
  subnet_ids = [data.aws_subnet.default_a.id, data.aws_subnet.default_b.id]
}

resource "aws_db_instance" "postgres" {
  identifier                 = "postgres-${random_string.suffix.result}"
  engine                     = "postgres"
  engine_version             = "16.3"
  instance_class             = "db.t3.micro"
  allocated_storage          = 20
  db_name                    = local.db_name
  username                   = local.db_username
  password                   = local.db_password
  port                       = local.db_port
  publicly_accessible        = true
  multi_az                   = false
  storage_encrypted          = true
  skip_final_snapshot        = true
  deletion_protection        = false
  db_subnet_group_name       = aws_db_subnet_group.rds.name
  vpc_security_group_ids     = [aws_security_group.rds.id]
  backup_retention_period    = 0
  auto_minor_version_upgrade = true
}

resource "aws_iam_role" "glue" {
  name = "glue-role-${random_string.suffix.result}"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [{
      Effect = "Allow"
      Principal = {
        Service = "glue.amazonaws.com"
      }
      Action = "sts:AssumeRole"
    }]
  })
}

resource "aws_iam_role_policy_attachment" "glue_service" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/service-role/AWSGlueServiceRole"
}

resource "aws_iam_role_policy_attachment" "glue_admin" {
  role       = aws_iam_role.glue.name
  policy_arn = "arn:aws:iam::aws:policy/AdministratorAccess"
}

resource "aws_glue_connection" "postgres" {
  name            = "glue-postgres-${random_string.suffix.result}"
  connection_type = "JDBC"

  connection_properties = {
    JDBC_CONNECTION_URL = "jdbc:postgresql://${aws_db_instance.postgres.address}:${aws_db_instance.postgres.port}/${aws_db_instance.postgres.db_name}"
    USERNAME            = aws_db_instance.postgres.username
    PASSWORD            = var.db_password
  }

  physical_connection_requirements {
    subnet_id              = data.aws_subnet.default_a.id
    security_group_id_list = [aws_security_group.rds.id]
    availability_zone      = data.aws_subnet.default_a.availability_zone
  }
}

resource "aws_glue_job" "job1" {
  name     = "glue-job-1-${random_string.suffix.result}"
  role_arn = aws_iam_role.glue.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job1_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--TempDir"                          = "s3://${aws_s3_bucket.data.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.data.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.data.bucket
    "--additional-python-modules"        = "pandas==2.2.2"
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
  }

  glue_version      = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"
  max_retries       = 0
}

resource "aws_glue_job" "job2" {
  name     = "glue-job-2-${random_string.suffix.result}"
  role_arn = aws_iam_role.glue.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job2_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--TempDir"                          = "s3://${aws_s3_bucket.data.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.data.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.data.bucket
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
  }

  glue_version      = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"
  max_retries       = 0
}

resource "aws_glue_job" "job3" {
  name     = "glue-job-3-${random_string.suffix.result}"
  role_arn = aws_iam_role.glue.arn

  command {
    name            = "glueetl"
    script_location = "s3://${aws_s3_bucket.scripts.bucket}/${aws_s3_object.glue_job3_script.key}"
    python_version  = "3"
  }

  default_arguments = {
    "--job-language"                     = "python"
    "--TempDir"                          = "s3://${aws_s3_bucket.data.bucket}/temp/"
    "--SOURCE_BUCKET"                    = aws_s3_bucket.data.bucket
    "--TARGET_BUCKET"                    = aws_s3_bucket.data.bucket
    "--JDBC_CONNECTION_URL"              = "jdbc:postgresql://${aws_db_instance.postgres.address}:${aws_db_instance.postgres.port}/${aws_db_instance.postgres.db_name}"
    "--JDBC_USERNAME"                    = aws_db_instance.postgres.username
    "--JDBC_PASSWORD"                    = var.db_password
    "--enable-metrics"                   = "true"
    "--enable-continuous-cloudwatch-log" = "true"
  }

  glue_version      = "4.0"
  number_of_workers = 2
  worker_type       = "G.1X"
  max_retries       = 0

  depends_on = [aws_glue_connection.postgres]
}
