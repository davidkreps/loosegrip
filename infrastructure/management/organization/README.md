# management/organization

The `loosegrip` organizational unit and everything under it, as decided in [ADR-0001](../../../docs/adr/0001-aws-organizational-unit-for-loosegrip.md) and [ADR-0005](../../../docs/adr/0005-aws-account-structure-billing-and-bootstrap.md). Must run in the **management account**.

| File | Contents |
|------|----------|
| `main.tf` | The organization itself (imported: policy types and trusted service access) and the `loosegrip` OU under its root |
| `root_access.tf` | Centralized root access: member accounts have no root credentials |
| `accounts.tf` | `infrastructure` and `web` OUs; accounts `loosegrip-shared-services` and `loosegrip-web-prod` |
| `guardrails.tf` | Two SCPs on the `loosegrip` OU: baseline (no leaving the org, no IAM access keys, no long-term root credentials) and region restriction |
| `budget.tf` | Monthly cost budget (USD 10 ceiling, credits excluded) with alerts at 50% and 100% actual and 100% forecast |
| `cost_monitoring.tf` | The default Cost Anomaly Detection monitor (imported) |

Accounts are never closed by Terraform (`close_on_deletion = false`, `prevent_destroy`), and `name` and `email` changes are ignored because the provider would replace the account. Rename through the Account Management `PutAccountName` API; change a root email through the console or the Account Management API. The organization also has `prevent_destroy`: destroying it would delete the organization.

## Variables you must supply

Root emails are built as `<local>+<account-name>@<domain>`. The organization ID and the anomaly monitor ARN are used only by the `import` blocks. `allowed_account_ids` is the management account ID: the provider refuses to plan or apply in any other account, so a wrong `AWS_PROFILE` fails safely. Copy `organization.auto.tfvars.example` to `organization.auto.tfvars` (git-ignored) and fill it in. Do not commit real values.

## Imported resources

The organization and the default anomaly monitor already exist, so they are imported, not created. Terraform disables any trusted service that is live but missing from `aws_service_access_principals`, so before changing that list, compare it with `aws organizations list-aws-service-access-for-organization`. After the first apply, the two `import` blocks and their variables can be removed.

## Apply (bootstrap: local state)

The state bucket does not exist yet ([ADR-0005](../../../docs/adr/0005-aws-account-structure-billing-and-bootstrap.md), bootstrap order), so first run uses local state. Add a git-ignored `backend_override.tf` that replaces the S3 backend:

```hcl
terraform {
  backend "local" {}
}
```

```sh
export AWS_PROFILE=loosegrip-management
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

Review the plan: 2 to import (the organization and the anomaly monitor), 11 to add (three OUs, two accounts, two policies, two attachments, one budget, and the root access features), and in-place changes only for adding the `account` and `iam` trusted services and default tags. Anything else, especially a change that removes `sso.amazonaws.com`, means stop. Account creation can take a few minutes.

## Migrate to S3 state later

After the state bucket exists in `loosegrip-shared-services`, delete `backend_override.tf`, copy `backend.hcl.example` to `backend.hcl`, and run `terraform init -backend-config=backend.hcl -migrate-state`. Then delete the local state file.

Commit the generated `.terraform.lock.hcl`.
