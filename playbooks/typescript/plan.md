---
name: typescript/plan
phase: planning
description: Plans a TypeScript task in rounds, with nobody present. Each round ends with a batch of questions for a human, or with the plan written as an OpenSpec change that follows the plan's contract and the TypeScript conventions.
---

# typescript/plan

## Applies to

TypeScript projects that already use OpenSpec (`openspec/` exists in the repository),
with the stock `spec-driven` schema. The plan is an OpenSpec change named exactly like
the task, in `openspec/changes/<task>/`; `typescript/build` and `typescript/audit`
read it.

## References

Paths are relative to this file. Read each one whole, before the step that names it.
If one cannot be read, do not plan from memory: that is a question for a human.

- `../shared/references/openspec-planning-rounds.md`: the procedure of a round.
- `../shared/references/openspec-plan-contract.md`: what each artifact must contain.
- `references/conventions.md`: how TypeScript code is laid out, named and tested.

## Steps

1. **Follow `openspec-planning-rounds.md`.** Its steps are the steps of this
   playbook. Where it says "the plan's contract" and "the conventions", it means the
   other two references.

2. **Before writing the plan** (its step 6), read the contract and the conventions.
   The contract decides the sections; the conventions decide what goes in them. On
   top of both, in a TypeScript project:

   - **Path comments.** Each block of `## Types & Signatures` starts with its file
     path as a comment, from the repository root in a workspace with several
     packages (`// apps/server/src/domain/widget/widget.ts`).
   - **Signatures, no bodies**, written with the libraries the project uses (the
     conventions' Zod and `better-result` are examples): the schema and type of each
     value object and entity, each domain service's interface and factory, each port,
     the errors, and the request and response shapes of each route.
   - **Test Plan groups** map to the conventions' kinds of test:

     | Test Plan group | Kind of test |
     |---|---|
     | 1. Through the entry point | Acceptance tests, per adapter (route, subscriber, task) |
     | 2. Real adapters | Infrastructure tests, per repository or client |
     | 3. Below the entry point | Value object tests; behaviour or property-based tests only where the conventions allow them |

   - **New dependencies.** A runtime package the change adds is named in `## Review`
     with the alternative it discarded; when the brief does not settle it, it is a
     question. Dev-only packages and `@types/*` are not material.
   - **`## Verification` in `tasks.md`** names the project's commands as
     `factory config --json` shows them (the same ones the gate runs). Where it shows
     none for a check, use the `package.json` script, run with the package manager
     the lockfile or `packageManager` field names. Never invent a command.
