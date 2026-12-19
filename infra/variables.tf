variable "region" {
  description = "Région AWS du lab"
  type        = string
  default     = "us-east-1"
}

variable "price_class" {
  description = "Classe de prix CloudFront : PriceClass_100 sert l'Amérique du Nord et l'Europe"
  type        = string
  default     = "PriceClass_100"
}
