# 0000. Record architecture decisions

- Status: accepted
- Date: 2026-10-01

## Context and problem statement

This project is built in the open, and its infrastructure and practices will evolve over a long time, often in small bursts of effort. Without a written record, the reasoning behind decisions is lost, and both future me and outside readers are left guessing why things are the way they are.

## Considered options

- No formal record (rely on commit messages and memory)
- Wiki or external documents
- ADRs stored in the repository, in Markdown

## Decision outcome

Chosen option: ADRs in the repository under `docs/adr/`, using the MADR format, one file per decision, numbered sequentially. They are versioned and reviewed with the code they describe.

### Consequences

- Good, because decisions are discoverable, diffable, and tied to the commits that implement them.
- Good, because transparency is an explicit goal of the project.
- Bad, because it adds a small amount of writing overhead per decision. Only decisions that are significant, costly to reverse, or non-obvious need an ADR.
