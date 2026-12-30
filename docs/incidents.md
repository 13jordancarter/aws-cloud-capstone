# Break-and-fix incident notes

Scenarios run on purpose to practice diagnosing problems from evidence.


## Scenario 1: Website down (504 Gateway Timeout)
- **Symptom:** ALB URL returned 504 after a long wait; `alb-unhealthy-targets` alarm fired.
- **Investigation:** Target health = unhealthy, reason `Target.Timeout` (network, not app). `curl localhost/health` via SSM Run Command returned 200, so the app was fine. The instance security group had no port 80 ingress.
- **Root cause:** The ALB → instance ingress rule was removed by hand (CloudTrail: `RevokeSecurityGroupIngress` by <user> at <time>). `terraform plan` showed the drift.
- **Fix:** `terraform apply` restored the rule from code. Target healthy within ~30 s, site back to 200.
- **Prevention:** Make security group changes only through Terraform pull requests; the unhealthy-targets alarm detects this within ~3 minutes.


## Scenario 2: Terraform fails (pipeline red)
- **Symptom:** `terraform validate` failed with 3 errors; nobody could deploy infrastructure.
- **Investigation:** Read each error's file, line and detail; `git diff` showed exactly 3 recent changes that matched.
- **Root cause:** (1) typo `aws_lb_target_group.ap` → undeclared resource; (2) `vpc_id` commented out → missing required argument (no default); (3) `public_subnet_ids[0]` passed a string where the module requires a list (ALB needs 2+ subnets).
- **Fix:** Reverted the bad changes (`git restore`), `validate` passed.
- **Prevention:** The Terraform pipeline runs `fmt -check` and `validate` on every pull request, so these errors block the PR before anything reaches AWS.
