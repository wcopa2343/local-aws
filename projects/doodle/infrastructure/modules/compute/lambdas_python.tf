# Placeholder code: the real code is uploaded by the deploy (scripts/*/deploy-python-lambdas)
data "archive_file" "placeholder" {
  type        = "zip"
  output_path = "${path.module}/placeholder.zip"
  source {
    content  = "def lambda_handler(event, context):\n    print('Hello from Terraform')\n    return {'statusCode': 200}"
    filename = "lambda_function.py"
  }
}

locals {
  python_runtime = "python3.14"
  python_handler = "lambda_function.lambda_handler"
}

# generate-thumbnails-from-image
resource "aws_lambda_function" "generate_thumbnails_from_image" {
  function_name    = "SET-${var.env_label}-thumbnailsFromImage"
  role             = var.lambda_execution_role_arn
  handler          = local.python_handler
  runtime          = local.python_runtime
  timeout          = 300
  memory_size      = 2048
  filename         = data.archive_file.placeholder.output_path
  source_code_hash = data.archive_file.placeholder.output_base64sha256
  layers           = [aws_lambda_layer_version.thumbnail.arn]

  environment {
    variables = {
      BUCKET_NAME = var.s3_bucket_name
      ENVIRONMENT = var.environment
    }
  }

  lifecycle {
    ignore_changes = [filename, source_code_hash]
  }

  tags = var.common_tags
}

resource "aws_lambda_event_source_mapping" "image_trigger" {
  event_source_arn = var.sqs_arns["generate_thumbnails_from_image"]
  function_name    = aws_lambda_function.generate_thumbnails_from_image.arn
  batch_size       = 10
}

# generate-thumbnails-from-pdf
resource "aws_lambda_function" "generate_thumbnails_from_pdf" {
  function_name    = "SET-${var.env_label}-thumbnailsFromPdf"
  role             = var.lambda_execution_role_arn
  handler          = local.python_handler
  runtime          = local.python_runtime
  timeout          = 300
  memory_size      = 512
  filename         = data.archive_file.placeholder.output_path
  source_code_hash = data.archive_file.placeholder.output_base64sha256
  layers           = [aws_lambda_layer_version.thumbnail.arn]

  environment {
    variables = {
      BUCKET_NAME = var.s3_bucket_name
      ENVIRONMENT = var.environment
    }
  }

  lifecycle {
    ignore_changes = [filename, source_code_hash]
  }

  tags = var.common_tags
}

resource "aws_lambda_event_source_mapping" "pdf_trigger" {
  event_source_arn = var.sqs_arns["generate_thumbnails_from_pdf"]
  function_name    = aws_lambda_function.generate_thumbnails_from_pdf.arn
  batch_size       = 10
}

# split-pdf-to-images (no trigger: direct invocation)
resource "aws_lambda_function" "split_pdf_to_images" {
  function_name    = "SET-${var.env_label}-splitPdfToImages"
  role             = var.lambda_execution_role_arn
  handler          = local.python_handler
  runtime          = local.python_runtime
  timeout          = 120
  memory_size      = 1024
  filename         = data.archive_file.placeholder.output_path
  source_code_hash = data.archive_file.placeholder.output_base64sha256
  layers           = [aws_lambda_layer_version.thumbnail.arn]

  environment {
    variables = {
      BUCKET_NAME = var.s3_bucket_name
      ENVIRONMENT = var.environment
    }
  }

  lifecycle {
    ignore_changes = [filename, source_code_hash]
  }

  tags = var.common_tags
}

# generate-pdf-from-image (no trigger: direct invocation with {bucket_name, source_key, dest_key})
resource "aws_lambda_function" "generate_pdf_from_image" {
  function_name    = "SET-${var.env_label}-PDF-FROM-IMAGE"
  role             = var.lambda_execution_role_arn
  handler          = local.python_handler
  runtime          = local.python_runtime
  timeout          = 120
  memory_size      = 1024
  filename         = data.archive_file.placeholder.output_path
  source_code_hash = data.archive_file.placeholder.output_base64sha256
  layers           = [aws_lambda_layer_version.thumbnail.arn]

  environment {
    variables = {
      BUCKET_NAME = var.s3_bucket_name
      ENVIRONMENT = var.environment
    }
  }

  lifecycle {
    ignore_changes = [filename, source_code_hash]
  }

  tags = var.common_tags
}
