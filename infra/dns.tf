# ================================================================================
# Cloudflare DNS Records
# ================================================================================
resource "cloudflare_dns_record" "it-tools-dns-record" {
  for_each = toset(["deployedby-sheikh.uk", "www.deployedby-sheikh.uk"])


  zone_id = var.cloudflare_zone_id
  name    = each.value
  type    = "CNAME"
  content = aws_lb.it-tools-alb.dns_name
  ttl     = 1
  proxied = false

}