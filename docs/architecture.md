# Architecture

```mermaid
flowchart LR
  user["User / browser"]
  dev["Developer"]

  subgraph github["GitHub"]
    repo["Repository: app + Terraform"]
    apppipe["App pipeline<br/>build → scan gate → push → deploy → smoke test → record tag"]
    infrapipe["Terraform pipeline<br/>PR: plan with read-only role<br/>merge: manual approval → apply"]
  end

  subgraph bootstrap["01-bootstrap (long-lived)"]
    roles["IAM roles via OIDC<br/>deploy / plan / apply"]
    ecr[("ECR: capstone-app<br/>scan on push")]
    state[("S3: Terraform state<br/>+ lock file")]
    release["SSM: release record<br/>deployed-tag"]
    trail["CloudTrail<br/>→ S3 audit bucket"]
  end

  subgraph vpc["VPC: 2 public subnets across 2 AZs"]
    alb["Application Load Balancer<br/>port 80"]
    ec2["EC2 t3.micro<br/>Docker → gunicorn → Flask"]
  end

  subgraph appdata["App config"]
    s3cfg[("S3: config file")]
    secret["SSM: SecureString secret"]
  end

  subgraph obs["Observability"]
    logs["CloudWatch Logs"]
    alarms["Alarms: CPU, status check,<br/>ALB unhealthy targets"]
    dash["CloudWatch dashboard"]
    sns["SNS → email"]
  end

  dev -->|"push / pull request"| repo
  repo --> apppipe
  repo --> infrapipe
  apppipe -->|"assume role (OIDC)"| roles
  infrapipe -->|"assume role (OIDC)"| roles
  apppipe -->|"push image"| ecr
  apppipe -->|"SSM Run Command: deploy.sh"| ec2
  apppipe -->|"write verified tag"| release
  infrapipe -->|"read / lock state"| state
  infrapipe -->|"create / update"| vpc

  user -->|"HTTP"| alb
  alb -->|"port 80 from ALB SG only<br/>health check /health"| ec2
  ec2 -->|"pull image"| ecr
  ec2 -->|"read tag at boot"| release
  ec2 -->|"GetObject config/*"| s3cfg
  ec2 -->|"GetParameter"| secret
  ec2 -->|"awslogs driver"| logs
  alarms --> sns
  logs --> dash
  alarms --> dash
```

**How to read it:** the developer only pushes code. GitHub Actions does everything else using short-lived OIDC credentials (no stored keys). Users reach the app only through the load balancer; the instance accepts traffic from nothing else. Long-lived pieces (the image registry, Terraform state, audit trail, IAM roles, release record) live in `01-bootstrap`, so the app environment can be destroyed and rebuilt at any time.
