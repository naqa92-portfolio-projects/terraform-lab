# Architecture

Two Terraform root modules, each with its own committed provider lockfile:

- `bootstrap/` is applied once from the workstation, with a local state. It creates the bucket that holds the state of `infra/` and the IAM role that CI assumes to plan.
- `infra/` describes the site: a private S3 bucket, served by a CloudFront distribution through an Origin Access Control. Its state lives in the bootstrap bucket, locked by an S3 lock file (`use_lockfile`), without a DynamoDB table.

Both root modules declare their resources through the official `terraform-aws-modules`: `s3-bucket` for the buckets and the page, `cloudfront` for the distribution and its Origin Access Control, `iam` for the plan role.

```mermaid
flowchart LR
  subgraph Poste["Workstation (devbox + Task)"]
    B["task bootstrap"]
    U["task up / task down"]
  end
  subgraph GitHub
    PR["Pull request"]
    CI["ci.yml"]
  end
  subgraph AWS["AWS us-east-1"]
    ST[("State bucket")]
    R["terraform-lab-plan role<br/>(read-only)"]
    S3[("Site bucket<br/>private")]
    CF["CloudFront<br/>+ OAC"]
  end
  IC["Infracost Cloud"]
  V(("Visitor"))

  B --> ST & R
  U -->|apply| S3 & CF
  U <-->|state| ST
  PR --> CI
  CI -->|OIDC| R
  R -->|read| ST & S3 & CF
  CI -->|base and head HCL| IC
  CI -->|plan and cost comments| PR
  V -->|HTTPS| CF -->|SigV4| S3
```

## What runs on a pull request

| Job | Role | Credentials |
|---|---|---|
| `check-infra`, `check-bootstrap` | `terraform fmt`, `init` without a backend against the lockfile, `validate`, informative Checkov scan | none |
| `plan` | `terraform plan` against the real state, posted as a single updated comment | read-only OIDC role |
| `infracost` | monthly cost of the base branch and of the PR, difference posted as a comment | Infracost API key |

The `check-*` jobs call a versioned copy of the `terraform-check` block from my central workflows: a public repository cannot call a private reusable workflow.

## What does not run in CI

`apply` and `destroy` run from the workstation: a single operator, no write key outside their machine. CI cannot change anything on the account: see [Keyless AWS access](securite.md).
