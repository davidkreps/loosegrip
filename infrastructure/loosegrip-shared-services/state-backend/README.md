# loosegrip-shared-services/state-backend

Creates the S3 bucket that holds Terraform state for every other stack ([ADR-0002](../../../docs/adr/0002-terraform-and-remote-state.md)), in the **`loosegrip-shared-services`** account, not the management account ([ADR-0005](../../../docs/adr/0005-aws-account-structure-billing-and-bootstrap.md), bootstrap step 3).

The bucket is named `loosegrip-terraform-state-<account id>`. That name must never be committed (the repo is public, [ADR-0004](../../../docs/adr/0004-secret-and-leak-prevention-for-a-public-repo.md)), so it lives only in the git-ignored `backend.hcl`. CI and the pre-commit hook reject any standalone 12-digit number.

## Prerequisites

- `management/organization` is applied, so the `loosegrip-shared-services` account exists.
- An SSO profile for that account, here called `loosegrip-shared-services`. Granting yourself access to a member account is not yet in code; until it is, it is a manual Identity Center assignment.

## Account guard

Copy `state-backend.auto.tfvars.example` to `state-backend.auto.tfvars` (git-ignored) and set the shared-services account ID. The provider then refuses to plan or apply in any other account, so a wrong `AWS_PROFILE` fails instead of creating the bucket in the wrong place.

## First apply (local state)

This stack creates the bucket its state will live in, so the first apply uses local state. Add a git-ignored `backend_override.tf` that replaces the S3 backend:

```hcl
terraform {
  backend "local" {}
}
```

```sh
export AWS_PROFILE=loosegrip-shared-services   # SSO session
terraform init
terraform plan -out=tfplan
terraform apply tfplan
```

The plan should show 7 resources to add, all `aws_s3_bucket*`.

## Migrate this stack's own state into the bucket

```sh
cp backend.hcl.example backend.hcl   # set bucket from `terraform output bucket_name`
rm backend_override.tf
terraform init -backend-config=backend.hcl -migrate-state   # answer yes
```

Then delete the local `terraform.tfstate*` files and commit the generated `.terraform.lock.hcl`. Other stacks use the same `backend.hcl` contents with their own `key`.
