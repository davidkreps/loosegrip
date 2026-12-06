# bootstrap/state-backend

Creates the S3 bucket that holds Terraform state for every other stack ([ADR-0002](../../../docs/adr/0002-terraform-and-remote-state.md)). Run once, from the **management account**.

## Apply

```sh
export AWS_PROFILE=loosegrip-management   # SSO session
terraform init
terraform apply
```

This first apply uses local state (`terraform.tfstate`, git-ignored).

## Migrate this stack's own state into the bucket

Add this file as `backend.tf` (substitute the `bucket_name` output):

```hcl
terraform {
  backend "s3" {
    bucket       = "<bucket_name output>"
    key          = "bootstrap/state-backend/terraform.tfstate"
    region       = "us-east-1"
    encrypt      = true
    use_lockfile = true
  }
}
```

Then `terraform init -migrate-state`, answer `yes`, and commit `backend.tf` (a bucket name is not a secret) and delete the local state files. After this, `backend.tf` is part of the stack.
