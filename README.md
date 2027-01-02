# AWS Cloud Capstone: a containerized app with Terraform, CI/CD, monitoring and auditing

I built this in December 2026 as the capstone of a five-month self-study plan toward an entry-level cloud engineering role. It brings together what I learned in earlier months (Linux, Terraform, Docker, GitHub Actions, CloudWatch and CloudTrail) into one system that deploys itself, watches itself, and can be torn down and rebuilt in minutes.

**Architecture diagrams:** [docs/architecture.md](docs/architecture.md) (request path and delivery path)

## What it does

A small Python Flask app runs in a Docker container on EC2, behind an Application Load Balancer. When I push app code, GitHub Actions builds the image, scans it for vulnerabilities, deploys it, checks that it's healthy, and records the version. When I change infrastructure, a pull request shows the Terraform plan, and nothing is applied until I approve it. No access keys are stored anywhere: GitHub uses OIDC, and the server uses an IAM role.

## How I built it, in order

1. **Foundation.** Terraform with remote state in an encrypted, versioned S3 bucket with locking, split into reusable modules: a network with two public subnets across two Availability Zones, and compute. The EC2 instance has no SSH port open; I manage it through SSM Session Manager.
2. **The app.** A Flask app with `/health` and `/info` endpoints, packaged in a production-style Dockerfile (gunicorn, non-root user, built-in health check). Images go to a private ECR repository with immutable tags. The app reads a config file from S3 and a secret from SSM Parameter Store through the instance role, using a least-privilege policy I checked with the IAM policy simulator.
3. **Automated deployment.** The pipeline builds the image, tags it with the commit SHA, pushes it to ECR, and deploys it through SSM Run Command. A script on the instance pulls the new image first, swaps the container, and health-checks it, so a failed deploy leaves the old version running. The last step records the verified version in SSM, and new instances deploy that version when they boot.
4. **Monitoring and auditing.** Container logs stream to CloudWatch Logs. Alarms for CPU, instance health and unhealthy load balancer targets email me through SNS, and a dashboard shows everything in one place. A multi-region CloudTrail trail with log file validation writes to a locked-down S3 bucket.
5. **Security gate.** Every image is scanned before it deploys. The pipeline blocks any critical vulnerability unless it's on a reviewed exceptions list with a reason and an expiry date.
6. **Infrastructure pipeline.** Terraform changes go through pull requests. A read-only role posts the plan as a PR comment. After merge, the apply waits for my approval in a protected GitHub environment, and only then can it assume the role that's allowed to change anything.
7. **Load balancer.** An ALB across both Availability Zones health-checks `/health`. The instance only accepts web traffic from the load balancer's security group.
8. **Break and fix.** I broke the system five ways on purpose and diagnosed each one from evidence. Notes are in [docs/incidents.md](docs/incidents.md).

## Troubleshooting highlights

- **Image scans stopped showing results.** I ruled out the image format, timing and the scan engine using the ECR APIs and CloudTrail, and found two causes: an empty registry-level scan rule that overrode the repository setting, and my pipeline checking an API field that's always empty.
- **504 vs. 502.** A 504 from the load balancer turned out to be a removed security group rule (traffic silently dropped). A 502 was a crash-looping container (nothing listening). Knowing the difference told me where to look first.
- **"Healthy" but broken.** After an IAM policy change, the site passed every health check while a feature failed with AccessDenied, a reminder that health checks don't cover dependencies.

## Screenshots

**The app reading its S3 config and SSM secret**
![App info endpoint](docs/screenshots/01-app-info-endpoint.png)

**GitHub Actions deploying automatically on push**
![App deploy pipeline](docs/screenshots/02-app-deploy-pipeline.png)

**CloudWatch dashboard: app logs and load balancer health**
![CloudWatch dashboard](docs/screenshots/03-cloudwatch-dashboard-alb.png)

**CPU alarm firing during a break-and-fix exercise**
![CPU alarm](docs/screenshots/04-cpu-alarm.png)

## Skills shown

AWS (EC2, VPC, Application Load Balancer, IAM and OIDC, S3, ECR, Systems Manager, CloudWatch, SNS, CloudTrail), Terraform (modules, remote state, CI/CD with plan review), Docker, GitHub Actions, Python and Flask, Linux, Git, and evidence-based troubleshooting.

## Cost and cleanup

Everything ran in us-east-1 on a t3.micro. I destroyed the app environment at the end of every work session; the long-lived pieces (state bucket, ECR, IAM roles, CloudTrail, release record) lived in a separate bootstrap layer so the rest could be rebuilt at any time. This kept costs low, and the whole account was cleaned up when the project ended.
