# ================================================================================
# ACM Certificate
# ================================================================================
resource "aws_acm_certificate" "it-tools-acm-certificate" {
  domain_name               = "deployedby-sheikh.uk"
  validation_method         = "DNS"
  subject_alternative_names = ["www.deployedby-sheikh.uk"]

  lifecycle {
    create_before_destroy = true
    prevent_destroy       = true
  }

  tags = {
    Name        = "it-tools-acm-certificate"
    Project     = var.project_name
    Environment = var.project_environment
    ManagedBy   = "terraform"
  }
}

# ================================================================================
# ACM Certificate Validation
# ================================================================================
resource "aws_acm_certificate_validation" "it-tools-acm-validation" {
  certificate_arn         = aws_acm_certificate.it-tools-acm-certificate.arn
  validation_record_fqdns = [for record in aws_acm_certificate.it-tools-acm-certificate.domain_validation_options : record.resource_record_name]
}