# IT-Tools on AWS ECS Fargate

An end-to-end deployment of [IT-Tools](https://github.com/CorentinTh/it-tools) onto AWS ECS Fargate, 
built from scratch to understand every layer of a production-style container deployment, 
networking, security, IAM, CI/CD, and observability.

**Live architecture diagram (hover for reasoning):** (https://AbdulSheikh903.github.io/ECS-End-To-End-Project/architecture.html)

## Status: Work in Progress (Stage 5 of 11)

This is an active learning project, not a finished showcase. Progress so far:

- [x] Stage 1 — AWS account setup, IAM, CLI, repo structure
- [x] Stage 2 — Dockerized IT-Tools locally
- [x] Stage 3 — Pushed image to ECR
- [x] Stage 4 — Terraform: VPC, subnets, routing
- [x] Stage 5 — Security Groups + IAM (in progress)
- [x] Stage 6 — ECS Fargate + ECR in Terraform
- [ ] Stage 7 — Application Load Balancer
- [ ] Stage 8 — HTTPS + custom domain
- [ ] Stage 9 — CloudWatch observability
- [ ] Stage 10 — CI/CD (GitHub Actions, OIDC, security scanning)
- [ ] Stage 11 — Docs, teardown, self-grade

## Why this project
This project showcases the end-to-end deployment of IT-Tools on AWS ECS Fargate using modern DevOps practices and tooling. It was built as a personal challenge to further strengthen my cloud and infrastructure engineering skills by implementing every layer of the deployment from scratch, rather than relying on managed abstractions or pre-built templates.

The objective is to deepen my understanding of production-style deployments while reinforcing best practices across infrastructure as code, containerisation, networking, security, CI/CD, and observability. Each stage is intentionally completed step by step to gain a deeper appreciation of how these technologies integrate to deliver secure, scalable, and maintainable cloud infrastructure.

## Tech Stack

| Layer | Choice |
|---|---|
| App | IT-Tools (static SPA, served via nginx) |
| Container | Docker |
| Registry | AWS ECR |
| Compute | AWS ECS Fargate |
| IaC | Terraform |
| CI/CD | GitHub Actions |

## Repo structure
 
    .
    ├── app/              # IT-Tools source
    ├── infra/            # Terraform (VPC, security groups, IAM, ECS, ALB...)
    ├── bootstrap/        # Terraform state backend (S3 + native locking)
    ├── Dockerfile
    ├── nginx.conf
    └── NOTES.md          # Working log, issues hit, decisions made, in first person
 
## Key decisions (so far)

- File-split Terraform structure instead of modules, see NOTES.md for the rationale behind this approach.
- S3 native state locking instead of DynamoDB.
- Security groups reference other security groups rather than raw CIDR ranges for all internal traffic.
- ACM certificate managed in the /dns stack so it remains persistent and isn't destroyed and recreated between Terraform sessions. This allows downstream stacks to consume it via data.terraform_remote_state.dns.outputs.certificate_arn.
- TLS termination at the Application Load Balancer (ALB) rather than at Cloudflare. Cloudflare DNS records are configured as DNS-only (not proxied), allowing the ALB listener to terminate HTTPS using the ACM certificate. I want this project to intentionally demonstrate AWS-native TLS termination and ALB listener configuration.

More detail and the full list of architectural trade-offs will be added here as each stage is completed. In the meantime, see NOTES.md for the running design log.



