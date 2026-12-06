# management/organization

Defines the `loosegrip` organizational unit directly under the organization root ([ADR-0001](../../../docs/adr/0001-aws-organizational-unit-for-loosegrip.md)). Must run in the **management account**.

## Prerequisite

The state bucket from [`bootstrap/state-backend`](../../bootstrap/state-backend/README.md).

## Apply

```sh
export AWS_PROFILE=loosegrip-management
cp backend.hcl.example backend.hcl   # then set the bucket name
terraform init -backend-config=backend.hcl
terraform plan -out=tfplan
terraform apply tfplan
```

The plan should show exactly one resource to add: `aws_organizations_organizational_unit.loosegrip`.

Commit the generated `.terraform.lock.hcl`.
