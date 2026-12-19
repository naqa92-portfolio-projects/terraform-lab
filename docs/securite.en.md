# Keyless AWS access

The `plan` job reads the AWS account without any key stored in GitHub. It exchanges the OIDC token GitHub issues for the job against temporary credentials valid for one hour, those of the `terraform-lab-plan` role.

## Who can assume the role

The role's trust policy, written by the `iam-role` module from `bootstrap/main.tf`, requires three claims in the token:

| Claim | Value | What it blocks |
|---|---|---|
| `iss` | `https://token.actions.githubusercontent.com` | a token issued by another provider |
| `aud` | `sts.amazonaws.com` | a token issued for another audience |
| `sub` | `repo:naqa92-portfolio-projects@258627946/terraform-lab@1502687618:pull_request` | any other repository, a repository recreated under the same name (the numeric IDs change), and any event other than a pull request |

A pull request opened from a fork receives neither an OIDC token nor a secret: the `plan` and `infracost` jobs only run on branches of the repository itself.

## What the role can do

- `s3:Get*` and `s3:List*` on the `terraform-lab-*` buckets: read the state and refresh the site bucket.
- `cloudfront:Get*` and `cloudfront:List*`: refresh the distribution and its Origin Access Control.

No write action. The plan runs with `-lock=false`, since the role cannot write the lock file: a plan does not modify the state.

## What stays on the workstation

`apply` and `destroy` use the operator's AWS profile, on their machine. The three values CI needs are repository secrets: the role's ARN and the name of the state bucket, set by `task secrets` without ever being displayed, and an Infracost CLI v2 token (`INFRACOST_API_KEY`), created in the Infracost dashboard; a v0.1 API key (`ico-…`) is rejected.
