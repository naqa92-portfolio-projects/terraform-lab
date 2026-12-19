# Pull request demo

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
