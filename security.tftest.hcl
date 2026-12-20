# The mock provider never contacts AWS or creates real infrastructure.
mock_provider "aws" {
  mock_resource "aws_s3_bucket" {
    defaults = {
      id                          = "portfolio-test-origin"
      arn                         = "arn:aws:s3:::portfolio-test-origin"
      bucket_regional_domain_name = "portfolio-test-origin.s3.us-east-1.amazonaws.com"
    }
  }
  mock_resource "aws_cloudfront_distribution" {
    defaults = {
      arn         = "arn:aws:cloudfront::123456789012:distribution/TESTONLY"
      domain_name = "example.cloudfront.net"
    }
  }
}

run "private_origin_and_https" {
  command = apply

  assert {
    condition = (
      aws_s3_bucket_public_access_block.site.block_public_acls &&
      aws_s3_bucket_public_access_block.site.block_public_policy &&
      aws_s3_bucket_public_access_block.site.ignore_public_acls &&
      aws_s3_bucket_public_access_block.site.restrict_public_buckets
    )
    error_message = "The origin must keep all S3 public access protections enabled."
  }

  assert {
    condition = (
      one(aws_s3_bucket_ownership_controls.site.rule).object_ownership == "BucketOwnerEnforced" &&
      one(one(aws_s3_bucket_server_side_encryption_configuration.site.rule).apply_server_side_encryption_by_default).sse_algorithm == "AES256"
    )
    error_message = "The origin must disable ACLs and enable server-side encryption."
  }

  assert {
    condition = (
      one(aws_cloudfront_distribution.site.default_cache_behavior).viewer_protocol_policy == "redirect-to-https" &&
      aws_cloudfront_origin_access_control.site.signing_behavior == "always" &&
      aws_cloudfront_origin_access_control.site.signing_protocol == "sigv4"
    )
    error_message = "Viewer traffic must redirect to HTTPS and origin requests must be signed."
  }

  assert {
    condition = (
      jsondecode(aws_s3_bucket_policy.site.policy).Statement[0].Action == "s3:GetObject" &&
      jsondecode(aws_s3_bucket_policy.site.policy).Statement[0].Principal.Service == "cloudfront.amazonaws.com" &&
      jsondecode(aws_s3_bucket_policy.site.policy).Statement[0].Condition.StringEquals["AWS:SourceArn"] == aws_cloudfront_distribution.site.arn &&
      jsondecode(aws_s3_bucket_policy.site.policy).Statement[1].Effect == "Deny" &&
      jsondecode(aws_s3_bucket_policy.site.policy).Statement[1].Condition.Bool["aws:SecureTransport"] == "false"
    )
    error_message = "The bucket policy must restrict the CloudFront grant to this distribution and deny insecure transport."
  }

  assert {
    condition = (
      aws_s3_object.index.key == "index.html" &&
      aws_s3_object.index.content_type == "text/html; charset=utf-8" &&
      !aws_s3_bucket.site.force_destroy
    )
    error_message = "Publish only the intended HTML object and protect unmanaged bucket objects during teardown."
  }
}

run "reject_invalid_resource_name" {
  command = plan
  variables {
    project_name = "Invalid_Name"
  }
  expect_failures = [var.project_name]
}
