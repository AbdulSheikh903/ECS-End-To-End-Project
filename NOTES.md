# Project Notes

## What I'm Building
Containerising IT-Tools and deploying it to AWS ECS Fargate with a full
production setup. Infrastructure managed with Terraform, automated deployments
through GitHub Actions, served over HTTPS on a custom domain via Cloudflare.
This mirrors how I would set up a real workload in a professional environment.

---

## Stages

### Stage 0 - Toolchain Setup 
Got everything in place before writing a single line of infrastructure.

- Fresh AWS account on the Free Plan, IAM user set up immediately,
  root account locked down with MFA and not used again after initial setup
- IAM user added to an AdministratorAccess group rather than attaching
  the policy directly to the user, which is the correct pattern for scalability
- Budget alert at $5 so nothing surprises me on the billing side
- All CLI work done inside Ubuntu on WSL2 rather than PowerShell,
  which keeps the environment consistent with how CI/CD runners behave
- AWS CLI v2 installed and authenticated, confirmed with aws sts get-caller-identity
  returning the IAM user ARN and not root
- Git configured with the correct email so commits link to my GitHub profile
- Repo created public on GitHub and cloned into Ubuntu
- Docker Desktop WSL2 integration enabled so Docker commands run inside Ubuntu

---

### Stage 1 - Run IT-Tools Locally 
Confirmed the app ran correctly in a container locally before touching AWS.
Deploying something untested locally is a bad habit worth avoiding from the start.

What was done:
- Confirmed docker ps worked cleanly inside Ubuntu with no daemon errors
- Pulled and ran the pre-built image from Docker Hub to confirm the app loaded
- Reviewed the two-stage Dockerfile in detail, cross referencing it against
  the build scripts in package.json to understand what each stage was doing
  and why the stages were separated the way they were
- Restructured the repo so the Dockerfile and nginx.conf sat at the root
  with the app source inside app/, then updated the COPY paths in the
  Dockerfile to reflect the new directory layout
- Built a personal image from the updated Dockerfile rather than relying
  on the upstream pre-built one
- Ran the personal image locally and confirmed it behaved identically
  to the pre-built version

Issues hit:
- Docker Desktop WSL2 connection failed on first attempt with a pipe error.
  Fixed by restarting Docker Desktop and confirming the Ubuntu WSL integration
  toggle was enabled in Docker Desktop settings.

Key concepts covered:
Multi-stage builds, nginx serving static files, port mapping between host and
container, build-time vs runtime variables, and image layer caching.

---
    
### Stage 2 - Push Image to ECR Manually
Pushed the locally built image to ECR by hand before any automation.
Doing this manually first meant the CI/CD pipeline that automates it later
would actually make sense rather than just being commands to copy.

What was done:
- Created a private ECR repository named it-tools in eu-west-2, set image
  tag mutability to immutable so pushed tags cannot be overwritten
- Authenticated Docker to ECR using aws ecr get-login-password piped into
  docker login, using AWS as the username and the registry URI as the server
- Tagged the local image with the full ECR repository URI so Docker knew
  where to send it on push
- Pushed the image and confirmed it appeared in the ECR console showing
  an image index, the architecture specific image at 30MB, and attestation
  metadata at 0MB

Issues hit:
- Initial docker login command failed with a non-TTY device error because
  the pipe between the AWS CLI and Docker could not open an interactive prompt.
  Fixed by adding --password-stdin to the docker login command so it reads
  the token from the pipe rather than trying to open a prompt.

Key concepts covered:
Private container registries, ECR authentication flow, image tagging with
a registry URI, image index vs architecture specific images, and why ECR
in the same region as ECS is preferable to pulling from Docker Hub.

---

### Stage 3 - Terraform Foundations
Starting small, breaking things intentionally, and reviewing
states before I have dozens of resources depending on it.

What was done:
- Installed Terraform in Ubuntu
- Reviewed state, providers, resources, and modules as separate concepts
- Wrote a minimal main.tf with just a provider block and run terraform init
- Wrote a single S3 bucket resource, plan it, apply it, verify it, destroy it
- Set up remote state in S3 with DynamoDB locking before any
  real infrastructure, so state is never local and never at risk
- Used terraform plan -out=tfplan to save a plan to a file rather than
  applying straight from a fresh plan. This closes the gap between
  reviewing a plan and applying it, since applying the saved file
  uses exactly what was reviewed rather than letting Terraform
  recalculate at apply time, which matters once multiple people or
  a CI/CD pipeline could be changing infrastructure at the same time.


Key concepts covered:
The plan/apply/destroy cycle, remote state, state locking, providers,
and the module pattern I will use throughout the rest of the project.

---

### Stage 4 - Networking (VPC)
Every resource in this project lives inside a VPC. Getting the network
right before deploying compute is non-negotiable.

What was done:
- Wrote Terraform for a VPC with 2 public and 2 private subnets
  spread across eu-west-2a and eu-west-2b
- Added an Internet Gateway for public subnet outbound access
- Added a NAT Gateway so ECS tasks in private subnets can make
  outbound requests without being publicly reachable
- Wired everything together with route tables
- Fixed duplicate resource error within vpc.tf file
- Organised into a vpc.tf and main.tf structure from the start
- Applied after predicted terraform plan, verified in console, then destroyed immediately
  NAT Gateway bills from the moment it exists regardless of traffic

Key concepts covered:
VPC design, public vs private subnet architecture, routing, Internet Gateway
vs NAT Gateway, Availability Zone redundancy, and decided between Terraform module and file-split structure.

---

### Stage 5 - Security Groups and IAM
Two separate but related concerns: what traffic can reach what,
and what AWS services are permitted to do what.

What was done:
- Wrote a security group for the ALB accepting inbound 80 and 443
  from the open internet
- Wrote a security group for ECS tasks accepting traffic only from
  the ALB security group, never directly from the internet
- Wrote an ECS task execution role scoped to only what ECS actually needs:
  pulling from ECR and writing logs to CloudWatch
- Understood the difference between IAM roles and IAM users, and between 
  when a project requires exection roles and task roles. In this case it-tools does 
  not require any task roles as the JS application works entirely within the users browser and 
  no AWS API calls happen from within the running app itself. 
 
Key concepts covered:
Stateful firewall rules, the ALB-only access pattern, IAM roles vs users,
least privilege scoping, and execution role vs task role specifically.

---

### Retrofit Pass - Tags, Provider Pinning, CIDR Right-Sizing, Variables (COMPLETE)
Before moving into Stage 6, went back over Stages 3-5 and applied a set of
industry-standard improvements identified through research, rather than carrying
gaps forward into the larger ECS/ALB stages.

What was done:
- Added a consistent tags block (Name, Project, Environment, ManagedBy)
  to every resource that supports tags across vpc.tf, security.tf, and
  iam.tf. Untagged resource types (route table associations, IAM policy
  attachments) were deliberately left alone since AWS does not support
  tags on them.
- Added description fields to every security group ingress/egress rule
  for console readability.
- Added a required_providers block pinning the AWS provider to ~> 6.0,
  visible directly in code rather than only recorded in the lock file.
- Added S3 bucket versioning to the bootstrap state bucket, allowing
  recovery from state corruption.
- Right-sized the VPC from a /16 (65,536 IPs) down to a /22 (1,024 IPs),
  with subnets changed from /24 to /25 to fit four subnets inside the
  smaller range with room for future growth.
- Extracted region and both availability zones into variables.tf,
  alongside the existing project_name and project_environment variables.
  Backend block region was left hardcoded, since Terraform
  does not support variables inside backend configuration blocks.

Issues hit:
- Attempted to rename the bootstrap S3 bucket's Terraform resource name
  for naming consistency. Since Terraform tracks resources by their local
  name rather than their real AWS name, this was interpreted as deleting
  the old bucket and creating a new one, which failed and could have
  destroyed the project's actual remote state bucket. Resolved using a
  moved block to tell Terraform the resource was renamed rather than
  replaced, with zero destructive changes in the resulting plan. Removed
  the moved block afterward once state settled.

Key concepts covered:
Resource tagging strategy, provider version pinning, S3 bucket versioning
for state recovery, non-octet-aligned CIDR subnetting, the moved block for
safely renaming resources without destroying them, and which Terraform
blocks can and cannot reference variables.


### Stage 6 - ECS Fargate
This is where the container actually runs on AWS. Fargate means no EC2
instances to manage, patch, or think about. AWS handles the underlying
compute and I just defined what the container needs.

What was done:
- Wrote Terraform for an ECS Cluster, Task Definition, and Service
- Task Definition specified the image URI from ECR, CPU and memory
  allocation, port mappings, and log configuration
- Service set up with deployment circuit breaker, rollback enabled, and 
  health check grace period. This is to automatically rollback the entire service 
  to the last known working revision in case of successive task failures with a new 
  deployment.
- Deployed tasks into private subnets with no public IP addresses assigned
- Verified tasks are running and healthy in the console for future reference
- Read logs from CloudWatch to confirm nginx is serving correctly


Issues hit:
Hit a partial apply failure: aws_ecs_service required an explicit
cluster argument, without it ECS defaulted to looking for a cluster
named "default" rather than the one actually created. terraform
validate didn't catch this since omitting cluster is syntactically
valid, just semantically wrong.

Key concepts covered:
ECS hierarchy (Cluster, Service, Task Definition, Container), Fargate vs EC2
launch type, CPU and memory units in ECS, private subnet task deployment,
and diagnosing failures through CloudWatch logs.

---

### Stage 7 - Application Load Balancer
The ALB is the only thing publicly reachable in this architecture.
Everything else sits behind it in private subnets.

What was done:
- Wrote Terraform for an internet-facing ALB in the public subnets
- Set up a target group pointing at the ECS service with a health check
- Added a listener on port 80 forwarding traffic to the target group
- Verified targets are healthy in the console
- Hit the ALB DNS name in a browser and confirmed the container [IT-Tools] loads
  and is served for the first time this project.

Issues hit:
- IT-Tools did not load initially as browser automatically upgraded URL to 
  HTTPS, whereas the app is only served on HTTP.
- During [terraform destroy], it took seven minutes to destroy the internet 
  gateway and ECS Service. This mya be due to having the active tab open on the 
  ALB's DNS Name, thus holding the open connection.

Key concepts covered:
ALB architecture, listeners, target groups, health checks, and the reasoning
behind why public-facing load balancers and private compute is the correct
separation of concerns.

---

### Stage 8 - HTTPS and Custom Domain (COMPLETE)
No production service runs on plain HTTP. This stage adds a real domain
and a valid certificate.

What was done:
- Purchased deployedby-sheikh.uk through Cloudflare Registrar, confirmed
  as registrar and DNS provider for the domain
- Wrote Terraform for an ACM certificate covering both the root domain
  and www subdomain via subject_alternative_names, using DNS validation
- Read the domain_validation_options output to get the actual CNAME
  records AWS needed published, and added both into Cloudflare DNS with
  proxy status set to DNS only so AWS could resolve them directly
- Moved the ACM certificate and validation into a dedicated dns/ working
  directory with its own separate state and backend key, so they are
  never caught in infra/'s per-session destroy cycle. Used terraform
  import to bring the existing certificate into dns/ state, then state rm
  to remove both from infra/ without destroying the real AWS resource.
- Added a certificate_arn output to dns/ and read it from infra/ using a
  terraform_remote_state data source, so the HTTPS listener could
  reference a certificate living in a completely separate state file
- Added an HTTPS listener on port 443 with the ACM certificate and a
  modern TLS security policy, forwarding to the target group
- Changed the port 80 listener from forwarding to a 301 redirect to
  HTTPS, so all plaintext traffic is bounced to the secure version
- Automated the Cloudflare DNS records via the Cloudflare provider, using
  for_each to create both root and www CNAME records pointing at the ALB
  DNS name, so they update automatically each time the ALB is recreated
- Passed the Cloudflare API token via a TF_VAR environment variable
  rather than hardcoding it, keeping the credential out of code and git

Issues hit:
- Root domain validated within minutes, but the www record sat in
  Pending Validation for a long time, then timed out. Root cause was the CNAME record
  name entered in Cloudflare was missing the www present in
  Terraform's actual output although I pasted it in, so it did not match what AWS was checking
  for. Fixed by hardcoding the record with the exact value from
  terraform output, including everything after the trailing dot.
- The aws_acm_certificate_validation resource cannot be imported, since
  it is a Terraform-only construct with no real AWS resource behind it.
  Handled by letting dns/ recreate it fresh, which is instant because the
  real certificate is already validated.

Key concepts covered:
ACM certificates and DNS validation, subject_alternative_names for
multi-domain certificates, separating long-lived resources into their own
working directory, terraform import and state rm for moving resources
between state files without destroying them, terraform_remote_state for
cross-directory references, HTTPS listeners and TLS termination at the
ALB, HTTP to HTTPS 301 redirects, managing a second provider (Cloudflare)
in one configuration, for_each for repeated resources, and passing secrets
via TF_VAR environment variables instead of hardcoding them.

---

### Stage 9 - CloudWatch Monitoring and Alarms
Most of the logging and metrics foundation was already built in Stage 6
(log group, Container Insights). This stage adds actual alerting on top
of it, so problems surface automatically instead of requiring someone to
notice.

What was done:
- Added an SNS topic with an email subscription for alarm notifications
- Added a CloudWatch alarm on ALB target group UnHealthyHostCount,
  firing if any host is unhealthy for 2 consecutive 1-minute checks
- Added a CloudWatch alarm on ALB HTTPCode_Target_5XX_Count, firing if
  more than 5 server errors occur within a 2-minute window
- Confirmed the SNS email subscription (one-time click required before
  any alarm can actually deliver a notification)
- Deliberately triggered the unhealthy host alarm to prove the full
  chain works end to end: forced the target group health check to fail,
  watched the target flip unhealthy, watched the alarm move from OK to
  ALARM, and received the actual SNS email. Screenshotted all three.
  Reverted afterward and confirmed both the target and alarm returned
  to a healthy state.

Issues hit:
- First attempt to force a failure changed the health check path to a
  nonexistent one, expecting a 404. This didn't work because nginx's
  SPA fallback (try_files -> index.html) serves index.html with a 200
  for any unmatched path, so the "broken" path was actually served
  successfully and the health check kept passing. Confirmed with a
  direct curl showing HTTP/2 200 on the bogus path.
- Fixed by keeping the real path (/) and instead adding a matcher
  expecting a specific success code the endpoint doesn't return.
  First tried matcher = "500", which AWS rejected outright, health
  check matchers must be in the 200-499 range, since a matcher
  describes what counts as healthy and AWS won't allow a server error
  code to be treated as a success condition. Used matcher = "404"
  instead, guaranteed to mismatch since / always returns 200.
- The 5xx alarm sat in "Insufficient data" throughout, which is
  expected and correct, the site never actually returned a 5xx, so
  the alarm has no data to evaluate, not a fault.

Key concepts covered:
CloudWatch alarms (namespace, metric name, statistic, comparison
operator, threshold, period, evaluation periods), SNS topics and
subscriptions, the email confirmation requirement for SNS, ALB health
check matchers and why they're restricted to the 2xx-4xx range, and
how the nginx SPA fallback affects failure-testing strategies since it
converts what would normally be a 404 into a 200.

---

### Stage 10 - CI/CD (COMPLETE)
Everything up to this point had been applied manually, from a terminal,
repetitively by me. This stage automates it, so a push to main safely builds,
scans, and deploys without anyone needing to run Terraform or Docker commands 
by hand.

What was done:
- Applied cicd/ (OIDC provider, IAM role scoped to this repo's main
  branch via the sub claim, least-privilege policy for ECR/ECS/PassRole).
  Left permanently applied, same as bootstrap/, since the pipeline needs
  it to always exist.
- Built build.yml: checkout, OIDC auth, ECR login, build, Grype scan
  (blocking on high/critical), push with a commit-SHA tag, then triggers
  deploy via needs.
- Built deploy.yml as a reusable workflow (workflow_call), all
  project-specific values passed as inputs rather than hardcoded.
  Fetches the live task definition, swaps only the image, deploys with
  wait-for-service-stability so the pipeline can't report false success.
- Added lifecycle.ignore_changes on task_definition and desired_count to
  aws_ecs_service, so Terraform stops fighting the pipeline over which
  revision is live. Documented why :latest still sits in ecs.tf as a
  deliberate, safe bootstrap-only value now that ignore_changes exists.
- Built pr-scan.yml: build + Grype scan only, deliberately zero AWS
  permissions, triggered by pull_request rather than push, so a PR can
  never reach AWS regardless of its contents.
- Configured branch protection on main requiring pr-scan's check to pass
  and disallowing bypass, including for admins.
- Proved enforcement live: opened a PR with a deliberately invalid
  Dockerfile base image tag, watched pr-scan fail, and screenshot the
  merge button genuinely disabled. Cleaned up the test branch after.
- Built the post-deploy health check job (Differentiator #2): curls the
  live domain after deploy, retries up to 5 times with a 10s backoff,
  only reports success on a real 200 from the actual public site rather
  than trusting ECS's internal view alone.
- Ran the complete pipeline live end to end: build -> deploy ->
  health-check, all three jobs green, service on a real commit-SHA
  image, verified over HTTPS on the live domain.

Issues hit:
- Dockerfile ran `npm install -g pnpm` unpinned. GitHub's fresh runner
  installed a newer major version incompatible with the project's
  pnpm 9.11.0 lockfile, so --frozen-lockfile failed. Never surfaced
  locally since local builds had cached an old pnpm from months ago.
  Fixed by pinning the exact version from package.json's packageManager
  field, same unpinned-dependency risk as :latest, different tool.
- Grype's hosted vulnerability database was 21 weeks stale (a known
  upstream Anchore issue). Fixed by raising GRYPE_DB_MAX_ALLOWED_BUILT_AGE, 
  which only relaxes the freshness check, not the severity-based fail condition.
- Once scanning a real database, Grype correctly found a real
  High-severity CVE (CVE-2023-52356) in libtiff, transitively pulled in
  by the Alpine base image. No fix exists upstream yet. Rather than
  lowering the severity threshold globally, added a scoped .grype.yaml
  ignore entry for this one CVE with a written justification, keeping
  the high/critical block active for everything else.
- After a fresh infra/ apply, the live domain returned
  DNS_PROBE_FINISHED_NXDOMAIN locally despite the pipeline's own health
  check passing from GitHub's runner. Most likely a stale local DNS
  cache holding a negative ("doesn't exist") result from while infra/
  was destroyed, not an infrastructure fault, confirmed since the site
  loaded fine from a phone on a different network.

Key concepts covered:
OIDC federated authentication, GitHub Actions workflow anatomy, uses vs
run, step outputs/IDs, reusable workflows via workflow_call and inputs,
job-level permissions not auto-inheriting into called workflows, needs
for job ordering, concurrency groups, Grype/severity-cutoff/fail-build,
vulnerability triage vs blanket threshold changes,
lifecycle.ignore_changes for CI/CD deployment ownership, branch
protection and its private-repo tier limitation, and OS-level vs
browser-level DNS caching.

All three differentiators now complete: OIDC auth, deployment circuit
breaker with rollback (Stage 6), post-deploy health check.

---

### Stage 11 - Documentation and Teardown
The project is not done until it is documented properly. This is also
where I make sure I am not paying for idle infrastructure.

To do:
- Take screenshots of every AWS resource before destroying anything
- Record a short demo of the live app
- Draw an architecture diagram in Excalidraw or draw.io
- Write a README that covers architecture, tech stack, request flow,
  infrastructure breakdown, engineering decisions with reasoning,
  real problems hit and how they were fixed, and future improvements
- Make sure terraform destroy runs cleanly and leaves nothing behind

---

## Cost Notes

NAT Gateway is the main cost driver. It bills from the moment it is created
at roughly 0.045 USD per hour, which is around 33 USD per month if left running.
The ALB is similar at roughly 0.018 USD per hour.

Rule for this project: terraform destroy at the end of every session,
terraform apply at the start of the next one.

Everything else at this scale is either free tier or negligible.

---

## Errors and Fixes

Logging problemS here as I go. This becomes the Challenges section
of the README at the end.

Format:
Problem:
Cause:
Fix:

---

## Git Commit Discipline [Remember m8]

Need to commit after every meaningful change, not at the end of a session with why, not just what.
Good: "fix ECS health check - security group had wrong port"
Bad: "fix bug"

Never commit .tfstate, .env, or anything containing credentials.
Always run terraform plan and read it fully before typing yes to apply.