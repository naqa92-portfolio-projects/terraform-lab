# terraform-lab

## What I built

For this personal lab I put a private S3 bucket behind CloudFront and automated Terraform reviews. A pull request adding a firewall shows me which resources would change and how much extra I would pay before I commit to the expense. [Follow the request](architecture.md).

## Why I chose this design

CI needs the actual state to produce a useful plan. I gave it temporary read-only access through OIDC. I apply changes from my workstation, which leaves me responsible for checking drift afterwards. [Design decisions](decisions.md).

## Deliberate failure injection in the lab

This exercise deliberately removes the local state while the deployed page stays intact. Terraform proposes creating a file that already exists. Restoring the state brings the plan back to zero changes without redeploying. [Replay the recovery](demo.md#state).

![Pull request workflow: checks, plan and cost, all green](img/ci-graph.png)

## Explore the lab

- **A plan on every pull request**: the `plan` job assumes a read-only AWS role through OIDC and posts the exact plan as a comment, updated on every push.
- **Cost before apply**: Infracost compares the base branch and the PR, and posts the monthly cost difference.
- **Static checks**: `terraform fmt`, `validate` against the provider lockfile and a Checkov scan, without credentials.
- **Keyless AWS access**: an IAM role restricted to this repository's PRs, read-only on the lab's resources only. See [Keyless AWS access](securite.md).
- **One change from end to end**: add a WAF in front of the site, read its plan and its price, decide. See [Pull request demo](demo.md).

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
