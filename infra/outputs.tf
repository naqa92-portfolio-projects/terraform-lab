output "site_url" {
  description = "URL du site servi par CloudFront"
  value       = "https://${module.cdn.cloudfront_distribution_domain_name}"
}

output "site_bucket" {
  description = "Bucket privé du contenu"
  value       = module.site_bucket.s3_bucket_id
}
