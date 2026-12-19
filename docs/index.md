# terraform-lab

Un site statique sur AWS, S3 privé derrière CloudFront, décrit en Terraform et piloté depuis le poste. Chaque pull request reçoit son `terraform plan` sur le state réel et son estimation de coût Infracost, sans aucune clé AWS stockée dans GitHub.

![Workflow de la pull request : contrôles, plan et coût, tous verts](img/ci-graph.png)

## Ce que le lab montre

- **Plan sur chaque pull request** : le job `plan` assume un rôle AWS en lecture seule par OIDC et poste le plan exact en commentaire, mis à jour à chaque push.
- **Coût avant l'apply** : Infracost compare la branche de base et la PR, et poste la différence de coût mensuel.
- **Contrôles statiques** : `terraform fmt`, `validate` sur le lockfile des providers et scan Checkov, sans identifiant.
- **Accès AWS sans clé** : un rôle IAM limité aux PR de ce dépôt, en lecture seule sur les seules ressources du lab. Voir [Accès AWS sans clé](securite.md).
- **Un changement de bout en bout** : ajouter un WAF devant le site, lire son plan et son prix, décider. Voir [Démo d'une pull request](demo.md).

Pourquoi l'apply reste sur le poste et ce que ça coûte : [Décisions](decisions.md).

## Lancer le lab

Prérequis : [devbox](https://www.jetify.com/devbox), qui fournit Terraform, l'AWS CLI, Infracost, Task et uv aux versions du dépôt, et un profil AWS avec les droits d'administration du compte.

```bash
git clone https://github.com/naqa92-portfolio-projects/terraform-lab.git
cd terraform-lab
devbox run -- task bootstrap   # bucket du state et rôle OIDC de plan
devbox run -- task up          # site S3 + CloudFront, environ 5 minutes
devbox run -- task verify      # aucune dérive, site en HTTPS, bucket fermé, doc construite
devbox run -- task down        # détruit tout
```

Sur un fork : `github_repository` (variable de `bootstrap/`) désigne le dépôt dont les PR assument le rôle, `github_sub_prefix` son préfixe OIDC immuable, et `task secrets REPO=<propriétaire>/<dépôt>` pose deux des trois secrets ([Accès AWS sans clé](securite.md)).
