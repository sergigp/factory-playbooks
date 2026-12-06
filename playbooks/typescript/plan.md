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

These files are not background reading: the contract and the conventions **are the
definition of the deliverable**. Building implements the plan and verification audits
it against exactly these files; a plan that misses a section of the contract, or names
paths, types and tests against the conventions, is sent back to planning. Never write
a plan from what you remember of them, or from what a plan usually looks like.

Paths are relative to this file. Read each one whole, before the step that names it,
and again in every round that writes or revises the plan. If one cannot be read, do
not plan from memory: that is a question for a human.

- `../shared/references/openspec-planning-rounds.md`: the procedure of a round.
- `../shared/references/openspec-plan-contract.md`: what each artifact must contain.
- `references/typescript.md`: the TypeScript conventions common to every side, plus
  `references/backend.md` for server code and `references/frontend.md` for browser
  code: read the ones for the code the task touches.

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
   - **Signatures, no bodies.** Only what shapes the change. Backend: the Zod schema
     and type of each value object and entity, each domain service's interface, each
     port, the errors. Frontend: each `lib/` function, and each schema it shares
     with the backend. A schema both sides use is declared once, at its path in the
     shared package; the other side's entries name it and do not repeat it. Left to
     building, by the specs and the conventions: a service's factory, the request
     and response shapes of a route, endpoint functions and their response schemas,
     query and mutation hooks, a screen's route, component props.
   - **Test Plan groups** map to kinds of test as the `## Test Plan groups` section
     of `backend.md` and of `frontend.md` say. Group 1 is listed by behaviour, as
     the contract asks. In a change on both sides, each group lists the backend's
     tests first, then the frontend's.
   - **New dependencies.** A runtime package the change adds is named in `## Review`
     with the alternative it discarded; when the brief does not settle it, it is a
     question. Dev-only packages and `@types/*` are not material.
   - **`## Verification` in `tasks.md`** names the project's commands as
     `factory config --json` shows them (the same ones the gate runs). Where it shows
     none for a check, use the `package.json` script, run with the package manager
     the lockfile or `packageManager` field names. Never invent a command.

3. **Check the plan against the contract before you commit it** (in its step
   "Write the plan": after the change validates, before the commit). Go through
   `openspec-plan-contract.md` section by section and confirm each artifact has what
   it asks for: every required section, in its order, nothing it forbids. Then check
   each path, type and test name against the conventions. `openspec validate` only
   checks the format; this check is what the next phases rely on.
