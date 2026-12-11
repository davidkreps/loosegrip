# AWS bootstrap runbook (manual steps)

One-time setup of the AWS management account, before any Terraform runs ([ADR-0005](../adr/0005-aws-account-structure-billing-and-bootstrap.md), bootstrap step 1). Each step is manual because it must exist before identity does. Remove a step from this list as soon as it can be code.

**Keep this repo public-safe.** Do not write account IDs, emails, the Identity Center start URL, or directory IDs into this file or anywhere in the repo. Use the placeholders below and keep real values in your password manager and your local AWS config.

You start with only a root login and no Identity Center.

## 1. Secure the root user

Sign in as root and, under Security credentials:

1. Register at least two MFA devices (AWS allows up to eight). Store the recovery path outside AWS.
2. Delete any root access keys. Root has none by design.
3. Set the alternate contacts (billing, security, operations) to monitored addresses.
4. After this runbook, stop using root for daily work. It is a break-glass identity.

([AWS root user best practices](https://docs.aws.amazon.com/IAM/latest/UserGuide/root-user-best-practices.html))

## 2. Check the organization

In AWS Organizations, Settings: confirm the feature set is **All features**. SCPs, Identity Center, and account renames require it. If it is consolidated-billing-only, enable all features first (this sends an approval flow to member accounts; there are none yet).

Optional: rename this account from `management` to `loosegrip-management` (Account settings).

## 3. Enable IAM Identity Center (organization instance)

Decide the region **before** you click: the primary Region cannot be changed afterwards, and changing it means deleting and recreating the instance ([docs](https://docs.aws.amazon.com/singlesignon/latest/userguide/enable-identity-center.html)). This repo uses **us-east-1** throughout.

1. Switch the console to the chosen region.
2. IAM Identity Center, Enable, choosing an **organization instance** (the recommended type for multi-account use, [docs](https://docs.aws.amazon.com/singlesignon/latest/userguide/identity-center-instances.html)) and a **single-Region** instance. Multi-Region needs a customer-managed multi-Region KMS key, which adds cost and complexity for no benefit at this scale.
3. Settings, Authentication: require MFA at sign-in for all users, and allow only phishing-resistant or authenticator-app devices you actually own.

## 4. Create your user and access

1. Users, Add user: `<your username>`, with your email. Complete the invite and register MFA.
2. Permission sets, Create: `AdministratorAccess` (AWS managed policy), session duration 4 hours. This is temporary and broad on purpose for the bootstrap. Replace it with narrower sets once the Terraform stacks exist, and remove it from the management account then.
3. AWS accounts, select the management account, Assign users or groups: your user with `AdministratorAccess`.

## 5. Configure the CLI profile

Install the AWS CLI v2, then:

```sh
aws configure sso
# SSO session name:       loosegrip
# SSO start URL:          <from the Identity Center console; do not commit>
# SSO region:             <the region chosen in step 3>
# SSO registration scopes: sso:account:access
# Then choose the management account and AdministratorAccess.
# CLI profile name:       loosegrip-management
```

```sh
aws sso login --profile loosegrip-management
aws sts get-caller-identity --profile loosegrip-management
```

The profile name `loosegrip-management` is what the repo's README and Terraform docs expect. The config lives in `~/.aws/config`, which is never committed (and agents are denied reading it).

## 6. Billing

1. Billing preferences: turn on Cost Explorer (UI is free; API calls cost per request, so do not poll it).
2. After any resource is tagged `Project`, activate the `Project` cost-allocation tag under Billing, Cost allocation tags.
3. Do not create the budget by hand: it is in the `management/organization` stack.

## 7. Read-only verification

Run these and confirm before applying any Terraform:

```sh
aws organizations describe-organization --profile loosegrip-management   # FeatureSet should be ALL
aws organizations list-accounts --profile loosegrip-management           # only the management account
aws service-quotas list-service-quotas --service-code organizations \
  --region us-east-1 --profile loosegrip-management                      # "Maximum number of accounts" (L-E619E033)
```

Checked 2026-12-11: feature set `ALL`, SCPs enabled on the root, one account (the management account, already named `loosegrip-management`), Identity Center instance `ACTIVE`, account quota 10, no budgets yet.

## Next

Apply `management/organization` and the rest, in the order in ADR-0005. Record in the ADR any surprise found here.
