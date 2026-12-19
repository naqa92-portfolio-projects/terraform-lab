# Pare-feu applicatif devant CloudFront : un WebACL de portée CLOUDFRONT se crée obligatoirement en us-east-1.
module "waf" {
  source  = "terraform-aws-modules/wafv2/aws"
  version = "~> 2.1"

  name           = "terraform-lab"
  scope          = "CLOUDFRONT"
  default_action = "allow"

  rules = {
    common = {
      priority        = 1
      override_action = "none"
      statement = {
        managed_rule_group_statement = {
          name        = "AWSManagedRulesCommonRuleSet"
          vendor_name = "AWS"
        }
      }
    }
    known-bad-inputs = {
      priority        = 2
      override_action = "none"
      statement = {
        managed_rule_group_statement = {
          name        = "AWSManagedRulesKnownBadInputsRuleSet"
          vendor_name = "AWS"
        }
      }
    }
  }
}
