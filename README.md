# Terraform AWS Static Website Lab

Infrastructure as code for an HTTPS static website served by Amazon CloudFront from a private Amazon S3 origin.

This portfolio lab develops the infrastructure side of my [AWS deployment project](https://github.com/kanishkabernard/Devops). It creates a new, dedicated bucket; it does not modify the existing deployment project's bucket.

**Status:** implementation with local validation and mocked tests. A live AWS deployment has not been performed or verified.

Validated on 20 December 2026 with Terraform 1.11.3 and AWS provider 6.75.0: formatting and configuration validation passed; both mocked test runs passed. GitHub Actions runs the same checks with Terraform 1.17.3.

## Architecture

```mermaid
flowchart LR
    Visitor[Website visitor] -->|HTTPS| CDN[CloudFront distribution]
    CDN -->|Signed HTTPS request via OAC| Origin[Private S3 origin]
    Terraform[Terraform configuration] --> CDN
    Terraform --> Origin
    HTML[index.html] -->|Explicit managed object| Origin
```

Direct anonymous S3 access is blocked. The website content is publicly accessible through CloudFront when deployed. Origin access control is not end-user authentication: do not put private data in the website.

## What this demonstrates

- Reproducible cloud infrastructure using Terraform variables, outputs, and a provider lock file.
- An S3 origin with Block Public Access, bucket-owner-enforced ownership, and SSE-S3 encryption.
- CloudFront origin access control with signed requests and a bucket policy restricted to the distribution ARN.
- HTTP-to-HTTPS redirection, a short cache policy, and response security headers.
- An explicit `index.html` upload instead of synchronizing the whole repository.
- Configuration validation and mocked tests without AWS credentials.

## Files

| File | Purpose |
| --- | --- |
| `main.tf` | Bucket, object, distribution, policies, and access controls |
| `versions.tf` | Terraform and provider requirements; provider tags |
| `variables.tf` | Region and validated project name |
| `outputs.tf` | Website URL, origin URL, bucket name, and distribution ID |
| `security.tftest.hcl` | Mocked security checks and invalid-name test |
| `index.html` | Small, self-contained website for the lab |
| `terraform.tfvars.example` | Example configuration |
| `.github/workflows/validate.yml` | Formatting, validation, and mocked tests |

## Validate without deploying

Install Terraform 1.7 or later, then run from this repository:

```bash
terraform init -backend=false -input=false
terraform fmt -check -recursive
terraform validate
terraform test
```

Initialization downloads the provider. The test file uses `mock_provider "aws"`: its simulated apply does not call AWS. These checks validate configuration and assertions; they do not prove that an AWS account has the permissions, quotas, or settings needed for deployment.

## Deploy in your own AWS lab account

Applying this configuration creates billable AWS resources. Review [S3 pricing](https://aws.amazon.com/s3/pricing/) and [CloudFront pricing](https://aws.amazon.com/cloudfront/pricing/), set an account budget, and use a dedicated lab account. Costs depend on storage, requests, and delivery traffic; this project does not guarantee a free deployment.

1. Authenticate with the AWS CLI using your approved temporary credentials or SSO profile. Confirm the account with `aws sts get-caller-identity`. The identity needs permissions to manage the S3 and CloudFront resources defined here; this repository does not grant permissions or create credentials.
2. Copy `terraform.tfvars.example` to `terraform.tfvars`, choose a commercial AWS region, and set a short project name. Local variable files are ignored by Git.
3. Review a plan, then apply it only if the account, resources, and costs are correct:

```bash
terraform init
terraform plan -out=lab.tfplan
terraform show lab.tfplan
terraform apply lab.tfplan
terraform output
```

CloudFront provisioning and deletion can take time. Keep Terraform running until it finishes. This lab uses the generated `cloudfront.net` domain and its default certificate; it does not require buying a domain.

## Verify after deployment

```bash
curl -I "$(terraform output -raw website_url)/"
curl -I "$(terraform output -raw origin_url)"
```

The CloudFront website should return HTTP 200, while the unsigned origin request should return HTTP 403. Open the website and confirm the demo page appears. Test the same CloudFront hostname using `http://` and confirm it redirects to HTTPS.

If CloudFront returns 403, check that the apply completed, the `index.html` object exists, and the bucket policy references the correct distribution ARN. After a fix, allow cached errors to expire before retrying. See [AWS origin access guidance](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html).

Change `index.html` and run another reviewed plan/apply to update the content. The object hash detects file changes; the short cache lifetime allows updates to become visible without an invalidation workflow.

## Cleanup and state

This lab keeps state locally. Keep state and saved plans private and backed up; they are ignored by Git. For collaboration, configure an encrypted remote backend with access controls and state locking before sharing management of these resources.

When finished, review a destroy plan for this lab:

```bash
terraform plan -destroy -out=destroy.tfplan
terraform show destroy.tfplan
terraform apply destroy.tfplan
```

The bucket has `force_destroy = false`: Terraform will remove its managed website object but will refuse to silently erase any extra, unmanaged objects. Inspect and handle those objects deliberately if cleanup reports a non-empty bucket. Verify cleanup in AWS and check for remaining charges.

## Scope and next steps

This is a single-page learning lab. It has no application backend, custom domain, WAF, access logging, CloudTrail data events, or alerting. Before treating it as an operational service, add encrypted access-log destinations, CloudTrail data events, CloudWatch metrics and alarms, an appropriate cache strategy, and a reviewed deployment role. S3 versioning and a recovery procedure are further improvements; the current content recovery mechanism is restoring the source from Git and reapplying it.

To make this stronger interview evidence, perform a deployment in your own lab account, record the checks above, add a screenshot, and explain the design choices and tradeoffs in your own words.

## References

- [AWS: restrict CloudFront access to an S3 origin](https://docs.aws.amazon.com/AmazonCloudFront/latest/DeveloperGuide/private-content-restricting-access-to-s3.html)
- [AWS: S3 security best practices](https://docs.aws.amazon.com/AmazonS3/latest/userguide/security-best-practices.html)
- [HashiCorp: provider mocking in Terraform tests](https://developer.hashicorp.com/terraform/language/tests/mocking)
- [Terraform AWS provider](https://registry.terraform.io/providers/hashicorp/aws/latest/docs)
