# terraform-lab

## Ce que j’ai construit

Pour mon site personnel de démonstration, j’ai placé un bucket S3 privé derrière CloudFront. J’ai automatisé la revue des changements Terraform. Sur la PR d’ajout d’un pare-feu, je peux lire les ressources touchées et le surcoût avant d’engager la dépense. [Voir le parcours](architecture.md).

## Pourquoi ce choix

La CI doit lire le state réel pour produire le plan. Je lui ai donné un rôle temporaire en lecture seule via OIDC. Je garde l’application des changements sur mon poste, à charge pour moi de vérifier ensuite la dérive. [Décisions](decisions.md).

## Panne volontairement provoquée en lab

L’exercice simule volontairement la perte du state local alors que la page déployée est intacte. Terraform propose de créer un fichier déjà présent. Restaurer le state suffit à retrouver un plan sans changement, sans redéployer. [Rejouer la récupération](demo.md#state).

![Workflow de la pull request : contrôles, plan et coût, tous verts](img/ci-graph.png)

## Explorer le lab

- **Plan sur chaque pull request** : le job `plan` assume un rôle AWS en lecture seule par OIDC et poste le plan exact en commentaire, mis à jour à chaque push.
- **Coût avant l'apply** : Infracost compare la branche de base et la PR, et poste la différence de coût mensuel.
- **Contrôles statiques** : `terraform fmt`, `validate` sur le lockfile des providers et scan Checkov, sans identifiant.
- **Accès AWS sans clé** : un rôle IAM limité aux PR de ce dépôt, en lecture seule sur les seules ressources du lab. Voir [Accès AWS sans clé](securite.md).
- **Un changement de bout en bout** : ajouter un WAF devant le site, lire son plan et son prix, décider. Voir [Démo d'une pull request](demo.md).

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
