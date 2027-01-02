# Architecture

## Request path: how a user reaches the app

```mermaid
flowchart LR
  user["User / browser"]
  alb["Application Load Balancer<br/>health check /health"]
  ec2["EC2 instance<br/>Docker → gunicorn → Flask"]
  s3cfg[("S3: config file")]
  secret["SSM: SecureString secret"]

  user -->|"HTTP :80"| alb
  alb -->|":80, ALB security group only"| ec2
  ec2 -->|"GetObject (instance role)"| s3cfg
  ec2 -->|"GetParameter (instance role)"| secret
```

The instance accepts web traffic only from the load balancer, and it reads its config and secret with its IAM role. No credentials are stored on the server.

## Delivery path: how code reaches AWS

```mermaid
flowchart TB
  dev["Developer"] -->|"push / pull request"| repo["GitHub repo"]

  subgraph app["App pipeline (03-app changes)"]
    a1["Build + vulnerability scan gate"] --> a2["Push image to ECR"]
    a2 --> a3["Deploy via SSM Run Command"]
    a3 --> a4["Smoke test through ALB"]
    a4 --> a5["Record tag in release record"]
  end

  subgraph infra["Terraform pipeline (02-terraform changes)"]
    t1["Plan on PR (read-only role)"] --> t2["Merge → manual approval"]
    t2 --> t3["Apply (apply role)"]
  end

  repo --> a1
  repo --> t1
```

Both pipelines authenticate to AWS with GitHub OIDC, so there are no stored access keys.

## Supporting pieces

- **Long-lived layer (`01-bootstrap`):** ECR image registry, Terraform state bucket with locking, OIDC IAM roles (deploy / plan / apply), CloudTrail audit trail, and the release record. These survive when the app environment is destroyed.
- **Observability:** container logs in CloudWatch Logs; alarms for CPU, instance status and unhealthy ALB targets, sent to email through SNS; one CloudWatch dashboard.
