# AWS Landing Zone with Terraform

A small multi-account landing zone: an AWS organization with guardrails, central audit logs and a secure baseline for the management account.

**Status: checked in CI with simulated AWS responses. This version has not been applied to a real AWS account.**

```mermaid
flowchart TB
  M[Management account<br/>Terraform runs here] --> O[AWS organization]
  O --> S[Security OU]
  O --> W[Workloads OU]
  O --> X[Sandbox OU]
  G[Guardrails] -. attached to .-> S & W & X
  T[Organization trail] -- API activity from every account --> L[(Log bucket)]
  C[AWS Config] --> L
```

## What is here

| Part | Creates |
|---|---|
| `bootstrap/` | The S3 bucket for Terraform state: versioned, encrypted, not public |
| `modules/organization/` | The organization, three OUs, optional member accounts and the guardrails |
| `modules/logging/` | A separate bucket for audit logs. Only this trail and AWS Config can write to it |
| `modules/security/` | An organization-wide CloudTrail, plus GuardDuty and AWS Config |
| `modules/account-baseline/` | Password policy, Access Analyzer, no public S3, EBS encryption by default |
| `modules/networking/` | VPC, two public and two private subnets, one NAT gateway |
| `environments/management/` | Puts the modules together |

## Guardrails

These are service control policies. They limit everyone in a member account, including its administrators.

| Guardrail | Stops |
|---|---|
| `protect-audit` | Leaving the organization, or switching off CloudTrail, Config or GuardDuty |
| `deny-root-user` | Using a member account's root user |
| `allowed-regions` | Using any region not on the list. Global services such as IAM are exempt |

They are attached to each OU, not to the organization root, so a new one can be tried on Sandbox first. They never apply to the management account, which is a reason to keep workloads out of it.

## Run it

Needs Terraform 1.10 or later, and credentials for an account that can become an organization's management account.

**This creates billable resources**, including a NAT gateway and GuardDuty. Read the plan before you apply it.

```bash
cd bootstrap
terraform init
terraform apply -var state_bucket_name=my-landing-zone-state

cd ../environments/management
cp backend.hcl.example backend.hcl                # set your state bucket
cp terraform.tfvars.example terraform.tfvars      # set your account ID and log bucket
terraform init -backend-config=backend.hcl
terraform plan
terraform apply
```

If the account already has an organization, import it first: `terraform import module.organization.aws_organizations_organization.this <organization-id>`.

## Checks

CI runs formatting, validation, `terraform test`, tflint and checkov. The tests use a mock AWS provider. They check, for example, that every OU gets every guardrail, that guardrails only deny, and that only this trail can write CloudTrail logs. They cannot show that AWS would accept the configuration. Accepted checkov findings are marked in the code with a reason.

## Known limits

- GuardDuty, AWS Config and the account baseline cover the management account only. CloudTrail covers every account.
- Logs are kept in the management account. A dedicated log account would be safer.
- Logs are encrypted with S3-managed keys, not a customer KMS key, and are not sent to CloudWatch Logs.
- The VPC is in the management account and has no flow logs. It would be better in a workload account.
- There is one NAT gateway, so private subnets depend on a single availability zone.

## Roadmap

- [ ] Apply it to a real account
- [ ] Log archive account, and GuardDuty and Config for every account
- [ ] Plan from GitHub Actions with OIDC
- [ ] Drift detection
