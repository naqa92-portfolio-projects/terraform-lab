# Socle appliqué une fois depuis le poste : bucket du state de infra/ et rôle en lecture seule que la CI assume pour le plan.
# Son propre state reste local (terraform.tfstate, ignoré par git).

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

variable "region" {
  description = "Région AWS du lab"
  type        = string
  default     = "us-east-1"
}

variable "github_repository" {
  description = "Dépôt GitHub dont les PR peuvent assumer le rôle de plan"
  type        = string
  default     = "naqa92-portfolio-projects/terraform-lab"
}

# Préfixe immuable du sub OIDC (identifiants numériques du propriétaire et du dépôt), qu'un dépôt renommé ou recréé sous le même nom ne reprend pas.
# gh api repos/<propriétaire>/<dépôt>/actions/oidc/customization/sub --jq .sub_claim_prefix
variable "github_sub_prefix" {
  description = "Préfixe du claim sub des jetons OIDC du dépôt"
  type        = string
  default     = "repo:naqa92-portfolio-projects@258627946/terraform-lab@1502687618"
}

resource "random_id" "suffix" {
  byte_length = 4
}

# force_destroy : `task down` retire le lab entier, versions du state comprises.
resource "aws_s3_bucket" "state" {
  bucket        = "terraform-lab-state-${random_id.suffix.hex}"
  force_destroy = true
}

resource "aws_s3_bucket_versioning" "state" {
  bucket = aws_s3_bucket.state.id

  versioning_configuration {
    status = "Enabled"
  }
}

resource "aws_s3_bucket_server_side_encryption_configuration" "state" {
  bucket = aws_s3_bucket.state.id

  rule {
    apply_server_side_encryption_by_default {
      sse_algorithm = "AES256"
    }
  }
}

resource "aws_s3_bucket_public_access_block" "state" {
  bucket                  = aws_s3_bucket.state.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Le fournisseur OIDC GitHub existe déjà dans le compte : un compte n'en porte qu'un par URL.
data "aws_iam_openid_connect_provider" "github" {
  url = "https://token.actions.githubusercontent.com"
}

# Seul un job déclenché par une PR de ce dépôt obtient ce sujet : une PR venue d'un fork ne reçoit pas de jeton OIDC.
data "aws_iam_policy_document" "trust" {
  statement {
    actions = ["sts:AssumeRoleWithWebIdentity"]

    principals {
      type        = "Federated"
      identifiers = [data.aws_iam_openid_connect_provider.github.arn]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:aud"
      values   = ["sts.amazonaws.com"]
    }

    condition {
      test     = "StringEquals"
      variable = "token.actions.githubusercontent.com:sub"
      values   = ["${var.github_sub_prefix}:pull_request"]
    }
  }
}

resource "aws_iam_role" "plan" {
  name                 = "terraform-lab-plan"
  description          = "Plan Terraform en lecture seule depuis les PR de ${var.github_repository}"
  assume_role_policy   = data.aws_iam_policy_document.trust.json
  max_session_duration = 3600
}

# Lecture du state et des ressources du lab pour le refresh du plan ; aucune écriture, le plan tourne avec -lock=false.
data "aws_iam_policy_document" "read" {
  statement {
    sid       = "ReadLabBuckets"
    actions   = ["s3:Get*", "s3:List*"]
    resources = ["arn:aws:s3:::terraform-lab-*", "arn:aws:s3:::terraform-lab-*/*"]
  }

  statement {
    sid       = "ReadCloudFront"
    actions   = ["cloudfront:Get*", "cloudfront:List*"]
    resources = ["*"]
  }
}

resource "aws_iam_role_policy" "plan" {
  name   = "terraform-lab-read"
  role   = aws_iam_role.plan.id
  policy = data.aws_iam_policy_document.read.json
}

output "state_bucket" {
  description = "Bucket du state de infra/"
  value       = aws_s3_bucket.state.bucket
}

output "plan_role_arn" {
  description = "Rôle assumé par le job plan"
  value       = aws_iam_role.plan.arn
}
