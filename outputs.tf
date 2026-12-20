output "website_url" {
  description = "Public HTTPS website URL, available after deployment completes."
  value       = "https://${aws_cloudfront_distribution.site.domain_name}"
}

output "bucket_name" {
  description = "Private S3 origin bucket managed by this configuration."
  value       = aws_s3_bucket.site.id
}

output "origin_url" {
  description = "Direct origin URL. An unsigned request should return HTTP 403."
  value       = "https://${aws_s3_bucket.site.bucket_regional_domain_name}/index.html"
}

output "distribution_id" {
  description = "CloudFront distribution ID for operational checks."
  value       = aws_cloudfront_distribution.site.id
}
