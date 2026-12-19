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
module "state_bucket" {
  source  = "terraform-aws-modules/s3-bucket/aws"
  version = "~> 5.18"

  bucket        = "terraform-lab-state-${random_id.suffix.hex}"
  force_destroy = true

  versioning = {
    enabled = true
  }

  server_side_encryption_configuration = {
    rule = {
      apply_server_side_encryption_by_default = {
        sse_algorithm = "AES256"
      }
    }
  }
}

# Seul un job déclenché par une PR de ce dépôt obtient ce sujet : une PR venue d'un fork ne reçoit pas de jeton OIDC.
# Le fournisseur OIDC GitHub existe déjà dans le compte : un compte n'en porte qu'un par URL.
module "plan_role" {
  source  = "terraform-aws-modules/iam/aws//modules/iam-role"
  version = "~> 6.12"

  name                 = "terraform-lab-plan"
  use_name_prefix      = false
  description          = "Plan Terraform en lecture seule depuis les PR de ${var.github_repository}"
  max_session_duration = 3600

  enable_github_oidc = true
  oidc_subjects      = ["${var.github_sub_prefix}:pull_request"]

  # Lecture du state et des ressources du lab pour le refresh du plan ; aucune écriture, le plan tourne avec -lock=false.
  create_inline_policy = true
  inline_policy_permissions = {
    ReadLabBuckets = {
      actions   = ["s3:Get*", "s3:List*"]
      resources = ["arn:aws:s3:::terraform-lab-*", "arn:aws:s3:::terraform-lab-*/*"]
    }
    ReadCloudFront = {
      actions   = ["cloudfront:Get*", "cloudfront:List*"]
      resources = ["*"]
    }
  }
}

output "state_bucket" {
  description = "Bucket du state de infra/"
  value       = module.state_bucket.s3_bucket_id
}

output "plan_role_arn" {
  description = "Rôle assumé par le job plan"
  value       = module.plan_role.arn
}
