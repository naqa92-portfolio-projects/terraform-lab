# terraform-lab

A static website on AWS, a private S3 bucket behind CloudFront, described in Terraform and driven from the workstation. Every pull request gets its `terraform plan` against the real state and its Infracost estimate, with no AWS key stored in GitHub.

![Pull request workflow: checks, plan and cost, all green](img/ci-graph.png)

## What the lab shows

- **A plan on every pull request**: the `plan` job assumes a read-only AWS role through OIDC and posts the exact plan as a comment, updated on every push.
- **Cost before apply**: Infracost compares the base branch and the PR, and posts the monthly cost difference.
- **Static checks**: `terraform fmt`, `validate` against the provider lockfile and a Checkov scan, without credentials.
- **Keyless AWS access**: an IAM role restricted to this repository's PRs, read-only on the lab's resources only. See [Keyless AWS access](securite.md).
- **One change from end to end**: add a WAF in front of the site, read its plan and its price, decide. See [Pull request demo](demo.md).

Why apply stays on the workstation, and what it costs: [Decisions](decisions.md).

## Run the lab

Prerequisites: [devbox](https://www.jetify.com/devbox), which provides Terraform, the AWS CLI, Infracost, Task and uv at the versions pinned in the repository, and an AWS profile with administrator rights on the account.

```bash
git clone https://github.com/naqa92-portfolio-projects/terraform-lab.git
cd terraform-lab
devbox run -- task bootstrap   # state bucket and OIDC plan role
devbox run -- task up          # S3 + CloudFront site, about 5 minutes
devbox run -- task verify      # no drift, site over HTTPS, bucket closed, docs built
devbox run -- task down        # destroys everything
```

On a fork: `github_repository` (a `bootstrap/` variable) names the repository whose PRs assume the role, `github_sub_prefix` its immutable OIDC prefix, and `task secrets REPO=<owner>/<repository>` sets two of the three secrets ([Keyless AWS access](securite.md)).
