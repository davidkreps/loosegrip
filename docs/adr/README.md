# Architecture Decision Records

We record significant decisions as ADRs, using the [MADR](https://adr.github.io/madr/) format. See [ADR-0000](0000-record-architecture-decisions.md) for why and how.

## Process

1. Copy [`template.md`](template.md) to `NNNN-short-title.md` using the next unused number.
2. Set status to `proposed`, open a pull request, and discuss there.
3. On merge, set status to `accepted`.
4. ADRs are immutable once accepted, apart from status. To change a decision, write a new ADR and mark the old one `superseded by ADR-NNNN`.

## What status means

An ADR's status records the state of the **decision** only (`proposed`, `accepted`, and so on). It does not say whether the decision has been implemented: `accepted` does not mean built or applied.

Implementation state is not tracked by hand, because a hand-kept record drifts. The real systems are the source of truth: `terraform plan` for infrastructure, the files and passing CI for repository tooling, and read-only queries for the rest. A `scripts/status` check that asks those systems directly is planned.

## Index

| ADR | Title | Status |
|-----|-------|--------|
| [0000](0000-record-architecture-decisions.md) | Record architecture decisions | accepted |
| [0001](0001-aws-organizational-unit-for-loosegrip.md) | Dedicated AWS Organizations OU for loosegrip | accepted |
| [0002](0002-terraform-and-remote-state.md) | Terraform with S3 remote state for infrastructure as code | accepted |
| [0003](0003-ci-and-repository-settings-as-code.md) | CI with GitHub Actions and repository settings as code | accepted |
| [0004](0004-secret-and-leak-prevention-for-a-public-repo.md) | Layered secret and leak prevention for a public repository | proposed |
| [0005](0005-aws-account-structure-billing-and-bootstrap.md) | AWS account structure, billing isolation, and bootstrap order | accepted |
