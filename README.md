# terraform-lab

Site statique S3 + CloudFront en Terraform, appliqué depuis le poste. Chaque pull request reçoit son `terraform plan` (rôle AWS en lecture seule par OIDC, sans clé) et son coût Infracost.

![Workflow de la pull request : contrôles, plan et coût](docs/img/ci-graph.png)

Documentation : https://naqa92-portfolio-projects.github.io/terraform-lab/

🇬🇧 English documentation: https://naqa92-portfolio-projects.github.io/terraform-lab/en/

```bash
devbox run -- task bootstrap   # bucket du state et rôle OIDC de plan
devbox run -- task up          # site S3 + CloudFront
devbox run -- task verify      # aucune dérive, site en HTTPS, bucket fermé, doc construite
devbox run -- task down        # détruit tout
```
