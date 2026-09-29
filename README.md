# IT-Tools on AWS ECS Fargate
An end-to-end deployment of [IT-Tools](https://github.com/CorentinTh/it-tools) onto AWS ECS Fargate,
built from scratch to understand every layer of a production-style container deployment:
networking, security, IAM, TLS, observability, and CI/CD.

**Live app:** https://deployedby-sheikh.uk
**Architecture diagram:** docs/images/architecture.png

## Why this project
This project demonstrates an end-to-end deployment of a real application on AWS ECS Fargate,
built layer by layer rather than relying on managed abstractions or pre-built templates. The
goal was to deepen practical understanding of production-style infrastructure: infrastructure
as code, containerisation, networking, security, CI/CD, and observability, and to be able to
explain why each decision was made.

Each stage was built deliberately, with the reasoning behind every choice documented as it
happened in `NOTES.md`, including the mistakes and how I went around diagnosing and fixing them.

## Request flow
```
User -> Route 53/Cloudflare DNS -> ALB (public subnet, HTTPS:443)
     -> ALB terminates TLS using ACM certificate
     -> forwards plain HTTP:80 internally to ECS task (private subnet)
     -> nginx serves the pre-built Vue SPA
     -> HTTP:80 requests to the ALB receive a 301 redirect to HTTPS
```

The ECS task has no public IP and is unreachable directly from the internet. It only accepts
traffic from the ALB's security group specifically, not from any CIDR range. The NAT Gateway
in the public subnet is unrelated to inbound traffic and it exists purely so the private-subnet
task can pull its image from ECR and reach AWS APIs outbound.

## Tech stack
| Layer | Choice |
|---|---|
| App | IT-Tools (static Vue SPA, client-side rendered, served via nginx) |
| Container | Docker (multi-stage build) |
| Registry | AWS ECR (immutable tags, image scanning) |
| Compute | AWS ECS Fargate |
| Load balancing / TLS | AWS ALB, ACM (TLS 1.3 policy) |
| DNS | Cloudflare (registrar + DNS, via Terraform provider) |
| IaC | Terraform (multi-working-directory: `infra/`, `dns/`, `cicd/`, `bootstrap/`) |
| Observability | CloudWatch (Container Insights, alarms), SNS |
| CI/CD | GitHub Actions, OIDC (no stored AWS keys), Grype container scanning |

## Infrastructure breakdown
| Directory | Contains | Lifecycle |
|---|---|---|
| `bootstrap/` | S3 state bucket, native locking | Permanent and applied once |
| `dns/` | ACM certificate, DNS validation | This is permanent and survives the `infra/` destroy cycles |
| `cicd/` | GitHub OIDC provider, IAM role/policy | Permanent and applied once |
| `infra/` | VPC, security groups, IAM execution role, ECS, ALB, CloudWatch, Cloudflare records | Ephemeral and destroyed at the end of every working session, reapplied at the start of the next |

Splitting these by lifecycle rather than keeping everything in one directory was to gain best practise 
muscle memory. `infra/` is torn down and rebuilt constantly to avoid paying for idle NAT Gateway/ALB time, 
but the ACM certificate takes real time to (re)validate via DNS, and the CI/CD trust relationship
needs to exist continuously for pipelines to authenticate. Neither belongs in the directory that
gets destroyed every session.

## Key decisions and trade-offs
- **File-split Terraform, not modules.** Modules do add value through reusable interfaces but this
  is a single-service, single-environment project with nothing to reuse a module for. I would
  modularise the moment a second service or environment appeared.
- **Security groups reference other security groups**, never raw CIDR ranges, for all internal
  traffic (ALB -> ECS).
- **No IAM task role.** IT-Tools is a static SPA making zero AWS API calls from inside the
  container; only the execution role (image pull, log shipping) is needed. Deliberately
  demonstrating the execution-role-vs-task-role distinction rather than adding an unused role.
- **VPC right-sized to /22** (1,024 addresses) with /25 subnets, rather than defaulting to /16,
  after doing the actual CIDR math to confirm four subnets fit with good headroom to spare.
- **ACM certificate isolated in its own `dns/` state**, migrated there with `terraform import`
  and `state rm` rather than destroy/recreate, specifically to avoid re-running the (slow) DNS
  validation process every session.
- **Deployment circuit breaker with rollback** on the ECS service, rather than blue/green or
  canary.
- **TLS terminates at the ALB, not Cloudflare.** Cloudflare DNS records are deliberately
  DNS-only (not proxied), and so the ALB listener genuinely does the TLS termination using the ACM
  certificate.
- **OIDC over long-lived AWS keys for CI/CD.** GitHub Actions authenticates via a IAM
  role scoped to this repo's `main` branch specifically (via the token's `sub` claim,
  `repo:AbdulSheikh903/ECS-End-To-End-Project:ref:refs/heads/main`), issuing credentials that
  expire in about an hour. And so no AWS key exists in GitHub Secrets.
- **Grype over Trivy** for container scanning as after researching given Trivy's GitHub Action was 
    compromised in a earlier 2026 supply-chain attack.
- **`lifecycle.ignore_changes` on the ECS service's task definition**, so Terraform stops
  fighting the pipeline over which revision is live once CI/CD owns deployments.
- **Repo made public** had to be done because GitHub doesn't enforce required status checks on
  private repos below the Team/Enterprise tier. Was a documented workaround after
  confirming no secrets exist anywhere in git history. Just being honest :)

## CI/CD pipeline
Three GitHub Actions workflows:

- **`pr-scan.yml`** - which runs on every pull request. Builds the image and scans it with Grype.
  Made so it has zero AWS permissions, since a PR could come from anywhere and shouldn't be
  able to touch AWS regardless of its contents. Required by branch protection on `main`, with
  admin bypass disabled. I tested live by opening a PR with a broken Dockerfile and
  confirming the merge button was genuinely disabled.
- **`build.yml`** - which runs on push to `main`. Checkout -> OIDC auth -> ECR login -> build -> Grype
  scan (blocking on high/critical) -> push, tagged with the commit SHA, and so never `:latest` ->
  triggers deploy.
- **`deploy.yml`** - a reusable workflow (`workflow_call`), all values are passed as inputs rather
  than hardcoded. Fetches the live task definition, swaps only the image, registers a new
  revision, and deploys with `wait-for-service-stability`, so the pipeline can't report false
  success on a deployment that's actually crash-looping.

A fourth job in `build.yml`, the post-deploy health check, curls the live public domain after
deploy (with retry/backoff) to confirm the whole chain, DNS, ALB, HTTPS, nginx, actually works
from the outside, and it's not just that ECS's internal health check passed.

## Challenges
*(Pulled from `NOTES.md` - see that file for the full running log.)*

- **Bootstrap bucket rename nearly destroyed the state bucket.** Renaming a Terraform local
  resource name is indistinguishable from delete-and-recreate unless handled with a `moved`
  block. Caught via `terraform plan` before applying.
- **Non-octet-aligned CIDR math.** Subnetting a /22 doesn't split cleanly on whole-octet
  boundaries the way /16 or /24 do, and so subnetting math was required instead of my earlier
  pattern-matching approach.
- **`nginx`'s SPA fallback defeated a path-based health check failure test.** `try_files ->
  index.html` serves a 200 for any unmatched path, so a deliberately "broken" health check
  path still returned success. Fixed by using a `matcher` mismatch instead.
- **A missing `iam:PassRole` / stale pnpm version / stale Grype vulnerability database / a real
  unfixed CVE in a transitive Alpine dependency** - each diagnosed and either fixed or
  explicitly documented as an accepted, justified exception (see `.grype.yaml`) rather than
  papered over by lowering the scan threshold globally.


## Future improvements
- Auto-scaling on request count per target (RPS) rather than CPU
- Fargate Spot capacity provider mix for cost reduction
- VPC endpoints to remove the NAT Gateway cost entirely
- Multi-environment (dev/staging/prod) via directory-per-environment, deliberately out of scope
  for this single-service project
- FireLens sidecar for external log shipping

## Repo structure
    .
    ├── app/              # IT-Tools source (vendored)
    ├── bootstrap/        # Terraform: S3 state backend, permanent
    ├── dns/              # Terraform: ACM certificate + validation, permanent
    ├── cicd/             # Terraform: GitHub OIDC provider + IAM role, permanent
    ├── infra/            # Terraform: VPC, security, IAM, ECS, ALB, CloudWatch - ephemeral
    ├── .github/workflows/# build.yml, deploy.yml, pr-scan.yml
    ├── Dockerfile
    ├── nginx.conf
    ├── .grype.yaml       # Documented, scoped CVE exceptions
    └── NOTES.md          # Full working log, first person, as it happened

## Cost
The only meaningfully cost-bearing resources are the NAT Gateway (~$0.045/hr) and the ALB
(~$0.018/hr). `infra/` is destroyed at the end of every working session and reapplied at the
start of the next, keeping cost effectively at zero between sessions. `bootstrap/`, `dns/`, and
`cicd/` cost nothing meaningful to leave running permanently.