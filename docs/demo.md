# Démo d'une pull request

Le site n'a pas de pare-feu applicatif : Checkov le signale parmi ses 14 constats (`CKV2_AWS_47`, pas de Web ACL avec les règles gérées contre Log4j devant CloudFront). La pull request de démonstration ajoute un AWS WAF avec deux groupes de règles gérés par AWS, et montre ce que ce changement ferait et coûterait avant de l'appliquer.

## Le changement

Le module `terraform-aws-modules/wafv2` crée un Web ACL de portée `CLOUDFRONT`, avec les groupes `AWSManagedRulesCommonRuleSet` et `AWSManagedRulesKnownBadInputsRuleSet`. La distribution le reçoit par `web_acl_id = module.waf.web_acl_arn`.

La pull request [#2](https://github.com/naqa92-portfolio-projects/terraform-lab/pull/2) porte ce changement. Elle reste ouverte : elle sert de démonstration et n'est jamais fusionnée.

## La CI de la pull request

![Les quatre jobs du workflow ci.yml, tous verts](img/ci-graph.png)

Les contrôles statiques tournent sur les deux modules (`check-infra`, `check-bootstrap`). Le plan attend que `infra/` passe ses contrôles ; Infracost tourne en parallèle. `check-infra` prend environ 4 minutes sur cette branche : Checkov télécharge les modules pour scanner leurs ressources, et le graphe du module `wafv2` est long à résoudre (5 s sans lui).

## Le plan

![Commentaire du plan Terraform sur la pull request](img/plan-comment.png)

`Plan: 1 to add, 1 to change, 0 to destroy` : le Web ACL est créé et la distribution reçoit son `web_acl_id`. La politique du bucket ne bouge pas : elle référence l'ARN de la distribution, qui reste le même. Rien n'est détruit : le site reste servi pendant l'apply.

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

Le lab est détruit entre deux démonstrations : sans bootstrap, le job `plan` de la pull request échoue faute de rôle à assumer. `task bootstrap`, `task secrets` puis `task up` le remettent en place.
