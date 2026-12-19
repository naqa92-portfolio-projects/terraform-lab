# Accès AWS sans clé

Le job `plan` lit le compte AWS sans aucune clé stockée dans GitHub. Il échange le jeton OIDC que GitHub émet pour le job contre des identifiants temporaires d'une heure, ceux du rôle `terraform-lab-plan`.

## Qui peut assumer le rôle

La politique de confiance du rôle, écrite par le module `iam-role` à partir de `bootstrap/main.tf`, exige trois claims du jeton :

| Claim | Valeur | Ce qu'il bloque |
|---|---|---|
| `iss` | `https://token.actions.githubusercontent.com` | un jeton émis par un autre fournisseur |
| `aud` | `sts.amazonaws.com` | un jeton émis pour un autre destinataire |
| `sub` | `repo:naqa92-portfolio-projects@258627946/terraform-lab@1502687618:pull_request` | tout autre dépôt, un dépôt recréé sous le même nom (les identifiants numériques changent), et tout événement qui n'est pas une pull request |

Une pull request ouverte depuis un fork ne reçoit ni jeton OIDC ni secret : les jobs `plan` et `infracost` ne tournent que sur les branches du dépôt lui-même.

## Ce que le rôle peut faire

- `s3:Get*` et `s3:List*` sur les buckets `terraform-lab-*` : lire le state et rafraîchir le bucket du site.
- `cloudfront:Get*` et `cloudfront:List*` : rafraîchir la distribution et son Origin Access Control.

Aucune action d'écriture. Le plan tourne avec `-lock=false`, puisque le rôle ne peut pas déposer le fichier de verrou : un plan ne modifie pas le state.

## Ce qui reste sur le poste

`apply` et `destroy` utilisent le profil AWS de l'opérateur, sur sa machine. Les trois valeurs dont la CI a besoin sont des secrets du dépôt : l'ARN du rôle et le nom du bucket de state, posés par `task secrets` sans jamais être affichés, et un jeton Infracost CLI v2 (`INFRACOST_API_KEY`), créé dans le tableau de bord Infracost ; une clé API v0.1 (`ico-…`) est refusée.
