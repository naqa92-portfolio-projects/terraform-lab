# Site statique : bucket S3 privé servi par CloudFront avec Origin Access Control. Appliqué depuis le poste, planifié en CI.

terraform {
  required_version = ">= 1.17.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.75"
    }
    random = {
      source  = "hashicorp/random"
      version = "~> 3.9"
    }
  }

  # bucket passé par -backend-config : il vient de bootstrap/.
  backend "s3" {
    key          = "infra/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}

provider "aws" {
  region = var.region

  default_tags {
    tags = {
      Project   = "terraform-lab"
      ManagedBy = "Terraform"
    }
  }
}

resource "random_id" "suffix" {
  byte_length = 4
}

module "site_bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 5.18"

  bucket        = "terraform-lab-site-${random_id.suffix.hex}"
  force_destroy = true

  # Seule cette distribution lit le bucket : la condition sur AWS:SourceArn refuse les autres distributions du compte.
  attach_policy = true
  policy        = data.aws_iam_policy_document.site.json
}

module "index" {
  source  = "terraform-aws-modules/s3-bucket/aws//modules/object"
  version = "~> 5.18"

  bucket       = module.site_bucket.s3_bucket_id
  key          = "index.html"
  file_source  = "${path.module}/../public/index.html"
  etag         = filemd5("${path.module}/../public/index.html")
  content_type = "text/html; charset=utf-8"
}

module "cdn" {
  source  = "terraform-aws-modules/cloudfront/aws"
  version = "~> 6.8"

  comment             = "terraform-lab"
  default_root_object = "index.html"
  price_class         = var.price_class
  http_version        = "http2and3"
  web_acl_id          = module.waf.web_acl_arn

  origin_access_control = {
    site = {
      origin_type      = "s3"
      signing_behavior = "always"
      signing_protocol = "sigv4"
    }
  }

  origin = {
    s3-site = {
      domain_name               = module.site_bucket.s3_bucket_bucket_regional_domain_name
      origin_access_control_key = "site"
    }
  }

  default_cache_behavior = {
    target_origin_id       = "s3-site"
    viewer_protocol_policy = "redirect-to-https"
    allowed_methods        = ["GET", "HEAD"]
    cached_methods         = ["GET", "HEAD"]
    cache_policy_name      = "Managed-CachingOptimized"
  }

  viewer_certificate = {
    cloudfront_default_certificate = true
    minimum_protocol_version       = "TLSv1"
  }
}

data "aws_iam_policy_document" "site" {
  statement {
    actions   = ["s3:GetObject"]
    resources = ["${module.site_bucket.s3_bucket_arn}/*"]

    principals {
      type        = "Service"
      identifiers = ["cloudfront.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "AWS:SourceArn"
      values   = [module.cdn.cloudfront_distribution_arn]
    }
  }
}
