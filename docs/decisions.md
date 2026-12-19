# Décisions

## Apply depuis le poste, plan en CI

Je travaille seul sur mes dépôts : un apply en CI (plan relu par identifiant de run, environnement protégé, relecteur obligatoire) ajoute des étapes et des minutes Actions sans second regard à attendre. La CI garde ce qui aide même seul : le plan exact et son coût sous les yeux avant de lancer `task up`.

**Ce que ça coûte** : l'état appliqué dépend de la discipline de l'opérateur. `task verify` le contrôle : `terraform plan -detailed-exitcode` échoue dès qu'il y a une dérive.

## Rôle en lecture seule plutôt que clés d'accès

Aucune clé longue durée à faire tourner ni à fuir : le jeton OIDC vit le temps du job, le rôle ne lit que les ressources du lab. Voir [Accès AWS sans clé](securite.md).

**Ce que ça coûte** : un bootstrap à appliquer une fois avant la première pull request.

## Verrou S3 natif plutôt que DynamoDB

Depuis Terraform 1.11, le verrou du state est un fichier dans le bucket (`use_lockfile`), et les arguments DynamoDB du backend S3 sont dépréciés. Une table DynamoDB en moins à créer, à payer et à détruire.

## Modules terraform-aws-modules plutôt que ressources écrites à la main

Chaque ressource AWS passe par un module officiel `terraform-aws-modules` (`s3-bucket`, `cloudfront`, `iam`, et `wafv2` dans la pull request de démo), comme sur mes autres projets Terraform. Les modules portent des valeurs par défaut éprouvées (accès public du bucket bloqué, confiance OIDC GitHub qui vérifie `iss`, `aud` et `sub`), et Renovate les monte comme un provider.

**Ce que ça coûte** : des adresses plus longues dans le plan (`module.cdn.aws_cloudfront_distribution.this[0]`), et un rôle de plan qui doit pouvoir lire tout ce que les modules créent.

## Checkov informatif

Le scan Checkov signale sans bloquer : les constats qui comptent pour un site de démonstration (journaux d'accès, WAF, réplication) ont un coût. La [démo](demo.md) en traite un, le WAF, et montre son prix avant de l'appliquer.

## Coût du lab

CloudFront et S3 restent dans l'offre gratuite d'AWS pour ce trafic : 0 $ par mois. `task down` détruit le site, puis le bucket du state et le rôle.
