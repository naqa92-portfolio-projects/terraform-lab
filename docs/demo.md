# Démo d'une pull request

Le site n'a pas de pare-feu applicatif : Checkov le signale parmi ses 14 constats (`CKV_AWS_68`, pas de WAF devant CloudFront ; `CKV2_AWS_47`, pas de règles gérées contre Log4j). La pull request de démonstration ajoute un AWS WAF avec deux groupes de règles gérés par AWS, et montre ce que ce changement ferait et coûterait avant de l'appliquer.

## Le changement

Une ressource `aws_wafv2_web_acl` de portée `CLOUDFRONT`, avec les groupes `AWSManagedRulesCommonRuleSet` et `AWSManagedRulesKnownBadInputsRuleSet`, rattachée à la distribution par `web_acl_id`.

La pull request [#2](https://github.com/naqa92-portfolio-projects/terraform-lab/pull/2) porte ce changement. Elle reste ouverte : elle sert de démonstration et n'est jamais fusionnée.

## La CI de la pull request

![Les quatre jobs du workflow ci.yml, tous verts](img/ci-graph.png)

Les contrôles statiques tournent sur les deux modules (`check-infra`, `check-bootstrap`). Le plan attend que `infra/` passe ses contrôles ; Infracost tourne en parallèle.

## Le plan

![Commentaire du plan Terraform sur la pull request](img/plan-comment.png)

`Plan: 1 to add, 2 to change, 0 to destroy` : le Web ACL est créé, la distribution reçoit son `web_acl_id`, et la politique du bucket, qui référence la distribution, est recalculée. Rien n'est détruit : le site reste servi pendant l'apply.

Le plan tourne sur le state réel avec un rôle en lecture seule, donc sans verrou (`-lock=false`). Il ne passe pas par les logs du job, et l'identifiant du compte AWS est masqué dans le commentaire, car le dépôt est public.

## Le coût

![Commentaire Infracost sur la pull request](img/infracost-comment.png)

Infracost compare la branche de base et la pull request : **+7 $ par mois**, dont 5 $ fixes pour le Web ACL et 2 $ pour les deux groupes de règles gérés. Le site seul ne coûte rien de fixe ; son coût dépend du trafic.

## La décision

Le plan et le prix suffisent pour trancher sans rien appliquer. Pour appliquer depuis le poste :

```bash
git switch demo/waf
devbox run -- task up
```
