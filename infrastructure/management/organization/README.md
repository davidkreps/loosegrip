# management/organization

The `loosegrip` organizational unit and everything under it, as decided in [ADR-0001](../../../docs/adr/0001-aws-organizational-unit-for-loosegrip.md) and [ADR-0005](../../../docs/adr/0005-aws-account-structure-billing-and-bootstrap.md). Must run in the **management account**.

| File | Contents |
|------|----------|
| `main.tf` | The `loosegrip` OU under the organization root |
| `accounts.tf` | `infrastructure` and `web` OUs; accounts `loosegrip-shared-services` and `loosegrip-web-prod` |
| `guardrails.tf` | Two SCPs on the `loosegrip` OU: baseline (no leaving the org, no IAM access keys, no root user) and region restriction |
| `budget.tf` | Monthly cost budget (USD 10 ceiling) with alerts at 50% and 100% actual and 100% forecast |

Accounts are never closed by Terraform (`close_on_deletion = false`, `prevent_destroy`), and `name` changes are ignored because the provider would replace the account. Rename through the Account Management `PutAccountName` API.

## Variables you must supply

Root emails are built as `<local>+<account-name>@<domain>`. Copy `organization.auto.tfvars.example` to `organization.auto.tfvars` (git-ignored) and fill it in. Do not commit real values.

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

Review the plan: three OUs, two accounts, two policies, two attachments and one budget (10 creates). Account creation can take a few minutes.

## Migrate to S3 state later

After the state bucket exists in `loosegrip-shared-services`, delete `backend_override.tf`, copy `backend.hcl.example` to `backend.hcl`, and run `terraform init -backend-config=backend.hcl -migrate-state`. Then delete the local state file.

Commit the generated `.terraform.lock.hcl`.
