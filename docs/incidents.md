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


## Scenario 3: App won't start (502 Bad Gateway)
- **Symptom:** ALB URL returned 502 Bad Gateway.
- **Investigation:** Target unhealthy, reason `Target.FailedHealthChecks` (path reachable, app not answering). Via SSM: `curl localhost/health` failed and `docker ps -a` showed the container `Restarting` (crash loop). CloudWatch Logs: gunicorn "Failed to find attribute 'appp' in 'app'".
- **Root cause:** Container started by hand with a wrong app reference (`app:appp` instead of `app:app`), so gunicorn exited on every start and Docker kept restarting it.
- **Fix:** Redeployed through the standard path (`/opt/capstone/deploy.sh <tag>` via SSM Run Command); health check passed, site back to 200.
- **Prevention:** Only deploy through the pipeline/`deploy.sh`, which uses the image's built-in command and fails the deploy if `/health` doesn't respond.


## Scenario 4: EC2 can't read S3 (partial outage)
- **Symptom:** Site up (`/health` 200, ALB healthy, no alarms), but `/info` showed `AccessDenied` calling `s3:GetObject`.
- **Investigation:** The error named who (the `capstone-dev-ec2-role` assumed-role session), the action (`s3:GetObject`), the resource (`config/message.txt`) and the reason ("no identity-based policy allows"). The role's inline policy had no S3 statement; the IAM policy simulator returned `implicitDeny`; CloudTrail `PutRolePolicy` showed <user> at <time>; `terraform plan` showed the drift.
- **Root cause:** The `ReadAppConfig` statement was removed from the instance role's policy by hand.
- **Fix:** `terraform apply` restored the policy from code; `/info` returned the S3 message again.
- **Lesson / prevention:** `/health` only checks that the process is alive, so dependency failures don't trip the ALB or alarms. Add a log-based alarm on `AccessDenied` (or a synthetic check of `/info`); make IAM changes only through Terraform PRs.


## Scenario 5: High CPU
- **Symptom:** "Server seems slow" report; `capstone-dev-cpu-high` ALARM email ~ 5 minutes after the load started. Site still returned 200 (the app was idle, so it still got CPU time).
- **Investigation:** `top` via SSM Run Command showed two `yes` processes at ~100% and ~94%; `docker stats` showed the app container at 0.01%, so the app wasn't the cause. CloudWatch CPUUtilization (5-minute averages) climbed from ~50% (partial first window) to ~100%; the dashboard showed it crossing the 70% threshold line.
- **Root cause:** Two runaway processes on the host consuming both vCPUs.
- **Fix:** `pkill yes` via SSM Run Command; CPU returned to idle, alarm went back to OK (OK email).
- **Lessons:** Check *what* is using the CPU before restarting or scaling the app. Alarm speed depends on metric resolution: basic monitoring (5-minute) vs. detailed monitoring (1-minute, extra cost). On burstable t3 instances, sustained high CPU also uses up CPU credits.
