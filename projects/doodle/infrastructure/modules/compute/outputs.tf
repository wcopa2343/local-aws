output "lambda_arns" {
  value = {
    generate_thumbnails_from_image = aws_lambda_function.generate_thumbnails_from_image.arn
    generate_thumbnails_from_pdf   = aws_lambda_function.generate_thumbnails_from_pdf.arn
    split_pdf_to_images            = aws_lambda_function.split_pdf_to_images.arn
    generate_pdf_from_image        = aws_lambda_function.generate_pdf_from_image.arn
    generate_pdf_from_html         = aws_lambda_function.generate_pdf_from_html.arn
    generate_pdf_from_ms           = aws_lambda_function.generate_pdf_from_ms.arn
  }
}
