# generate-pdf-from-html
resource "aws_lambda_function" "generate_pdf_from_html" {
  function_name = "SET-${var.env_label}-SS-HTML-To-PDF"
  role          = var.lambda_execution_role_arn
  package_type  = "Image"
  image_uri     = "public.ecr.aws/lambda/python:3.10"
  timeout       = 300
  memory_size   = 1024

  environment {
    variables = {
      BUCKET_NAME                = var.s3_bucket_name
      ENVIRONMENT                = var.environment
      CONVERSION_TIMEOUT_SECONDS = "120"
      MAX_FILE_SIZE_MB           = "50"
    }
  }

  lifecycle {
    ignore_changes = [image_uri]
  }

  tags = var.common_tags
}

resource "aws_lambda_event_source_mapping" "html_trigger" {
  event_source_arn = var.sqs_arns["html_conversion"]
  function_name    = aws_lambda_function.generate_pdf_from_html.arn
  batch_size       = 10
}

# generate-pdf-from-ms
resource "aws_lambda_function" "generate_pdf_from_ms" {
  function_name = "SET-${var.env_label}-SS-MS-To-PDF"
  role          = var.lambda_execution_role_arn
  package_type  = "Image"
  image_uri     = "public.ecr.aws/lambda/python:3.10"
  timeout       = 600
  memory_size   = 10240

  environment {
    variables = {
      BUCKET_NAME                = var.s3_bucket_name
      ENVIRONMENT                = var.environment
      CONVERSION_TIMEOUT_SECONDS = "600"
      MAX_FILE_SIZE_MB           = "60"
    }
  }

  lifecycle {
    ignore_changes = [image_uri]
  }

  tags = var.common_tags
}

resource "aws_lambda_event_source_mapping" "office_trigger" {
  event_source_arn = var.sqs_arns["office_conversion"]
  function_name    = aws_lambda_function.generate_pdf_from_ms.arn
  batch_size       = 10
}

# Internal resource renames to match the aws-lambda repo folders
moved {
  from = aws_lambda_function.convert_html_to_pdf
  to   = aws_lambda_function.generate_pdf_from_html
}

moved {
  from = aws_lambda_function.convert_msdoc_to_pdf
  to   = aws_lambda_function.generate_pdf_from_ms
}
