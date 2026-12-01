# Pillow + PyMuPDF layer for python3.14 (downloaded zip, see docs/ssd/restructure D4)
resource "aws_lambda_layer_version" "thumbnail" {
  layer_name          = "SET-${var.env_label}-Doodle-pillow-pymupdf"
  filename            = "${path.module}/../../external-resources/layer_thumbnail.zip"
  source_code_hash    = filebase64sha256("${path.module}/../../external-resources/layer_thumbnail.zip")
  compatible_runtimes = ["python3.14"]
}
