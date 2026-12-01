resource "aws_sqs_queue" "generate_thumbnails_from_image" {
  name                       = "SET-${var.env_label}-thumbnailsFromImage-queue"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 86400
  tags                       = var.common_tags
}

resource "aws_sqs_queue" "generate_thumbnails_from_pdf" {
  name                       = "SET-${var.env_label}-thumbnailsFromPdf-queue"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 86400
  tags                       = var.common_tags
}

resource "aws_sqs_queue" "html_conversion" {
  name                       = "SET-${var.env_label}-SS-HTML-To-PDF-queue"
  visibility_timeout_seconds = 300
  message_retention_seconds  = 86400
  tags                       = var.common_tags
}

resource "aws_sqs_queue" "office_conversion" {
  name                       = "SET-${var.env_label}-SS-MS-To-PDF-queue"
  visibility_timeout_seconds = 3600 # >= 6x the SET-*-SS-MS-To-PDF timeout (600s)
  message_retention_seconds  = 86400
  tags                       = var.common_tags
}
