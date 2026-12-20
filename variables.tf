variable "aws_region" {
  description = "AWS commercial region for the S3 origin. CloudFront is global."
  type        = string
  default     = "us-east-1"
}

variable "project_name" {
  description = "Short lowercase name used as the prefix for new lab resources."
  type        = string
  default     = "cloud-devops-lab"

  validation {
    condition     = can(regex("^[a-z][a-z0-9-]{1,22}[a-z0-9]$", var.project_name))
    error_message = "Use 3–24 lowercase letters, digits, or hyphens; start with a letter and end with a letter or digit."
  }
}
