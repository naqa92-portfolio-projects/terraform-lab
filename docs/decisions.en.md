# Decisions

## Apply from the workstation, plan in CI

I work alone on my repositories: an apply in CI (plan reviewed by run ID, protected environment, mandatory reviewer) adds steps and Actions minutes with no second pair of eyes to wait for. CI keeps what helps even when working alone: the exact plan and its cost in front of you before running `task up`.

**What it costs**: the applied state depends on the operator's discipline. `task verify` checks it: `terraform plan -detailed-exitcode` fails as soon as there is drift.

## A read-only role rather than access keys

No long-lived key to rotate or leak: the OIDC token lives as long as the job, and the role only reads the lab's resources. See [Keyless AWS access](securite.md).

**What it costs**: a bootstrap to apply once before the first pull request.

## Native S3 locking rather than DynamoDB

Since Terraform 1.11, the state lock is a file in the bucket (`use_lockfile`), and the DynamoDB arguments of the S3 backend are deprecated. One less DynamoDB table to create, pay for and destroy.

## terraform-aws-modules rather than hand-written resources

Every AWS resource goes through an official `terraform-aws-modules` module (`s3-bucket`, `cloudfront`, `iam`, and `wafv2` in the demo pull request), as in my other Terraform projects. The modules carry proven defaults (public access to the bucket blocked, GitHub OIDC trust that checks `iss`, `aud` and `sub`), and Renovate updates them like a provider.

**What it costs**: longer addresses in the plan (`module.cdn.aws_cloudfront_distribution.this[0]`), and a plan role that must be able to read everything the modules create.

## Informative Checkov

The Checkov scan reports without blocking: the findings that matter for a demo site (access logs, WAF, replication) have a cost. The [demo](demo.md) handles one of them, the WAF, and shows its price before applying it.

## Cost of the lab

CloudFront and S3 stay within the AWS free tier for this traffic: $0 per month. `task down` destroys the site, then the state bucket and the role.
