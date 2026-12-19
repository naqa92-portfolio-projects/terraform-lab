# Démo d'une pull request

Le site n'a pas de pare-feu applicatif : Checkov le signale parmi ses 14 constats (`CKV_AWS_68`, pas de WAF devant CloudFront ; `CKV2_AWS_47`, pas de règles gérées contre Log4j). La pull request de démonstration ajoute un AWS WAF avec deux groupes de règles gérés par AWS, et montre ce que ce changement ferait et coûterait avant de l'appliquer.

## Le changement

Une ressource `aws_wafv2_web_acl` de portée `CLOUDFRONT`, avec les groupes `AWSManagedRulesCommonRuleSet` et `AWSManagedRulesKnownBadInputsRuleSet`, rattachée à la distribution par `web_acl_id`.
