# ================================================================================
# Outputs
# ================================================================================
output "alb_dns_name" {
  value = aws_lb.it-tools-alb.dns_name
}

output "acm_validation_record" {
  value = aws_acm_certificate.it-tools-acm-certificate.domain_validation_options
}