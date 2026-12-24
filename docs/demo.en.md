# Pull request demo

## Deliberate failure injection in the lab — lost state {#state}

This exercise deliberately hides Terraform’s local state after deploying a copy of the website. It reproduces a symptom from [an AWS operator’s account](https://tryingthings.wordpress.com/2021/03/31/lessons-learned-after-losing-the-terraform-state-file/) of losing a state file. It uses the local provider in a temporary directory, with no AWS resources or credentials.

**The problem.** A clean plan becomes a request to create the very same page. Has the file disappeared, or has Terraform lost track of it?

**Diagnosis.** The exercise compares the deployed page with its source byte for byte. They still match. Only the state file was moved. Terraform lost the binding between `local_file.index` and the file. On a shared backend I would first check the bucket, key and workspace. Reading an empty state from the wrong location could give the same symptom.

**Why restore instead of applying?** Creating the page again could overwrite an existing file. The exercise keeps the plan unapplied and restores the snapshot captured immediately before the failure. It checks that the address is back, the plan exits with no changes and the page still matches. On a shared backend, first rule out concurrent writes and check the snapshot’s identity and freshness. See [HashiCorp’s recovery guide](https://developer.hashicorp.com/terraform/cli/state/recover).

**Replay from the repository root**

```bash
devbox run -- task demo:state
```

```text
Panne volontaire : page intacte, state absent.
  # local_file.index will be created
Plan: 1 to add, 0 to change, 0 to destroy.
local_file.index
No changes. Your infrastructure matches the configuration.
State restauré, page inchangée.
```

## Reviewing the firewall change

The site has no web application firewall: Checkov reports it among its 14 findings (`CKV2_AWS_47`, no Web ACL with the managed Log4j rules in front of CloudFront). The demo pull request adds an AWS WAF with two AWS-managed rule groups, and shows what this change would do and cost before applying it.

## The change

The `terraform-aws-modules/wafv2` module creates a Web ACL with `CLOUDFRONT` scope and the `AWSManagedRulesCommonRuleSet` and `AWSManagedRulesKnownBadInputsRuleSet` groups. The distribution receives it through `web_acl_id = module.waf.web_acl_arn`.

Pull request [#2](https://github.com/naqa92-portfolio-projects/terraform-lab/pull/2) carries this change. It stays open: it is the demo and is never merged.

## The pull request's CI

![The four jobs of ci.yml, all green](img/ci-graph.png)

Static checks run on both modules (`check-infra`, `check-bootstrap`). The plan waits for `infra/` to pass its checks; Infracost runs in parallel. `check-infra` takes about 4 minutes on this branch: Checkov downloads the modules to scan their resources, and the graph of the `wafv2` module is slow to resolve (5 s without it).

## The plan

![Terraform plan comment on the pull request](img/plan-comment.png)

`Plan: 1 to add, 1 to change, 0 to destroy`: the Web ACL is created and the distribution receives its `web_acl_id`. The bucket policy does not move: it references the distribution's ARN, which stays the same. Nothing is destroyed: the site keeps being served during the apply.

The plan runs against the real state with a read-only role, so without a lock (`-lock=false`). It does not go through the job logs, and the AWS account ID is masked in the comment, because the repository is public.

## The cost

![Infracost comment on the pull request](img/infracost-comment.png)

Infracost compares the base branch and the pull request: **+$7 per month**, of which $5 fixed for the Web ACL and $2 for the two managed rule groups. The site alone has no fixed cost; what it costs depends on traffic.

## The decision

The plan and the price are enough to decide without applying anything. To apply from the workstation:

```bash
git switch demo/waf
devbox run -- task up
```

The lab is destroyed between demos: without the bootstrap, the pull request's `plan` job fails because it has no role to assume. `task bootstrap`, `task secrets` then `task up` bring it back.
