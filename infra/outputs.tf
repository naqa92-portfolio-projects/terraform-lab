output "site_url" {
  description = "URL du site servi par CloudFront"
  value       = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "site_bucket" {
  description = "Bucket privé du contenu"
  value       = aws_s3_bucket.site.bucket
}
