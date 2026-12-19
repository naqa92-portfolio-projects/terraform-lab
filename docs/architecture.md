# Architecture

Deux racines Terraform, chacune avec son lockfile de providers commité :

- `bootstrap/` s'applique une fois depuis le poste, avec un state local. Il crée le bucket qui porte le state de `infra/` et le rôle IAM que la CI assume pour planifier.
- `infra/` décrit le site : un bucket S3 privé, servi par une distribution CloudFront à travers un Origin Access Control. Son state vit dans le bucket du bootstrap, verrouillé par un fichier de verrou S3 (`use_lockfile`), sans table DynamoDB.

Les deux racines déclarent leurs ressources par les modules officiels `terraform-aws-modules` : `s3-bucket` pour les buckets et la page, `cloudfront` pour la distribution et son Origin Access Control, `iam` pour le rôle de plan.

```mermaid
flowchart LR
  subgraph Poste["Poste (devbox + Task)"]
    B["task bootstrap"]
    U["task up / task down"]
  end
  subgraph GitHub
    PR["Pull request"]
    CI["ci.yml"]
  end
  subgraph AWS["AWS us-east-1"]
    ST[("Bucket du state")]
    R["Rôle terraform-lab-plan<br/>(lecture seule)"]
    S3[("Bucket du site<br/>privé")]
    CF["CloudFront<br/>+ OAC"]
  end
  IC["Infracost Cloud"]
  V(("Visiteur"))

  B --> ST & R
  U -->|apply| S3 & CF
  U <-->|state| ST
  PR --> CI
  CI -->|OIDC| R
  R -->|lecture| ST & S3 & CF
  CI -->|HCL base et tête| IC
  CI -->|commentaires plan et coût| PR
  V -->|HTTPS| CF -->|SigV4| S3
```

## Ce qui tourne sur une pull request

| Job | Rôle | Identifiants |
|---|---|---|
| `check-infra`, `check-bootstrap` | `terraform fmt`, `init` sans backend sur le lockfile, `validate`, scan Checkov informatif | aucun |
| `plan` | `terraform plan` sur le state réel, posté en commentaire unique mis à jour | rôle OIDC en lecture seule |
| `infracost` | coût mensuel de la branche de base et de la PR, différence postée en commentaire | clé API Infracost |

Les jobs `check-*` appellent une copie versionnée du bloc `terraform-check` de mes workflows centraux : un dépôt public ne peut pas appeler un workflow réutilisable privé.

## Ce qui ne tourne pas en CI

`apply` et `destroy` se lancent depuis le poste : un seul opérateur, aucune clé d'écriture hors de sa machine. La CI ne peut rien modifier sur le compte : voir [Accès AWS sans clé](securite.md).
