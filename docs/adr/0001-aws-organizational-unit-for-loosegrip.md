# 0001. Dedicated AWS Organizations OU for loosegrip

- Status: accepted
- Date: 2026-10-01

## Context and problem statement

loosegrip.com will be hosted in AWS and is expected to grow into a hub for several unrelated personal projects. An AWS Organization already exists with a management (root) account. We need to decide where loosegrip's accounts live in the organization hierarchy so that guardrails (Service Control Policies, tag policies, backup policies) and account grouping can be applied to this project as a unit, without affecting anything else in the organization.

## Decision drivers

- Isolate blast radius: workloads must live in member accounts, never in the management account.
- Apply guardrails (SCPs) to the project's accounts as a group.
- Leave room to add accounts (e.g. prod, non-prod, logging) and sub-OUs later without restructuring.
- Keep it cheap and simple; this is a personal project.

## Considered options

1. Create accounts directly under the organization root, with no OU.
2. A single OU named `loosegrip` directly under the root; accounts and sub-OUs added later.
3. Pre-build a full OU tree now (e.g. `loosegrip/workloads/prod`, `loosegrip/workloads/nonprod`, `loosegrip/security`).
4. A separate AWS Organization for loosegrip.

## Decision outcome

Chosen option 2: create one OU named `loosegrip` as a direct child of the organization root, managed with Terraform ([ADR-0002](0002-terraform-and-remote-state.md)) from the management account.

Nothing else is created in this step. Member accounts, sub-OUs, and SCPs will each get their own change (and an ADR where the choice is non-trivial). Sub-OUs are deferred until there is a concrete need, since OUs are cheap to add and moving accounts between them is easy.

### Consequences

- Good, because SCPs and other policies can be attached once, at the OU, and inherited by every loosegrip account.
- Good, because other future projects can get sibling OUs with independent guardrails.
- Good, because it is a small, easily reversible step.
- Bad, because the OU is empty until accounts are created; it provides no protection by itself.
- Bad, because the Organizations API only permits changes from the management account (or a delegated administrator for some services), so this stack must run with management-account credentials. That access should be limited to a small number of people and short-lived SSO sessions.
- Neutral: the OU name is the project name, so renaming the project means renaming the OU (an in-place update, not a recreation).

## Pros and cons of the options

### 1. No OU

- Good, because there is nothing to create.
- Bad, because policies cannot be scoped to the project, and retrofitting later means moving accounts.

### 3. Full OU tree now

- Good, because the structure is in place ahead of time.
- Bad, because it speculates about a layout before we know what accounts exist, and empty OUs are noise.

### 4. Separate organization

- Good, because it isolates billing and the control plane completely.
- Bad, because it duplicates the management account, root user, and billing setup, and it is unnecessary overhead for a single owner.

## More information

- Revisit when a second account is added, to decide on sub-OUs and a first SCP baseline.
- AWS guidance: [Organizing your AWS environment using multiple accounts](https://docs.aws.amazon.com/whitepapers/latest/organizing-your-aws-environment/organizing-your-aws-environment.html).
