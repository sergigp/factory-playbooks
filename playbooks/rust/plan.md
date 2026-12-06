---
name: rust/plan
phase: planning
description: Plans a Rust task in rounds, with nobody present. Each round ends with a batch of questions for a human, or with the plan written as an OpenSpec change that follows the plan's contract and the Rust conventions.
---

# rust/plan

## Applies to

Rust projects (a `Cargo.toml` at the root, a single crate or a workspace) that already
use OpenSpec (`openspec/` exists in the repository), with the stock `spec-driven`
schema. The plan is an OpenSpec change named exactly like the task, in
`openspec/changes/<task>/`; `rust/build` and `rust/audit` read it.

A browser app written in TypeScript in the same repository (a web UI the Rust server
serves) is planned with the TypeScript conventions named below.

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
- `references/rust.md`: the Rust conventions.
- Only when the task touches a TypeScript browser app in the repository:
  `../typescript/references/typescript.md` and `../typescript/references/frontend.md`.

## Steps

1. **Follow `openspec-planning-rounds.md`.** Its steps are the steps of this
   playbook. Where it says "the plan's contract" and "the conventions", it means the
   other references.

2. **Before writing the plan** (its step 6), read the contract and the conventions.
   The contract decides the sections; the conventions decide what goes in them. On
   top of both, in a Rust project:

   - **Path comments.** Each block of `## Types & Signatures` starts with its file
     path as a comment, from the repository root in a workspace with several crates
     (`// crates/server/src/domain/widget/widget.rs`).
   - **Signatures, no bodies.** Only what shapes the change: each domain struct and
     enum with its fields or variants, no derives; each value object's constructor;
     each entity transition; each domain service's `…Api` trait; each port trait;
     each use-case error enum and its variants; each domain event variant with its
     fields. A function is written as its signature ending in `;`, even where Rust
     would need a body. A schema change is a block with the migration's file path
     and its SQL. Left to building, by the specs and the conventions: handlers and
     their extractors, request and response DTOs, subscribers and task handlers,
     CLI arguments, derives, `new` of a service.
   - **Test Plan groups** map to kinds of test as the `## Test Plan groups` section
     of `rust.md` says, and of `frontend.md` for browser code. Group 1 is listed by
     behaviour, as the contract asks. In a change on both sides, each group lists
     the Rust tests first, then the frontend's. Test names are
     `it_should_…`, the module path given once per group when it is not obvious
     (`application/http/channels/tests.rs`).
   - **New dependencies.** A crate the change adds to `[dependencies]`, or a feature
     it turns on in one, is named in `## Review` with the alternative it discarded;
     when the brief does not settle it, it is a question. Dev-dependencies are not
     material.
   - **Contract tests.** An adapter that talks to a third party gets its contract
     test in group 2, as `rust.md` describes it; the plan does not make it part of the
     fast suite.
   - **`## Verification` in `tasks.md`** names the project's commands as
     `factory config --json` shows them (the same ones the gate runs). Where it shows
     none for a check, use the project's own script for it (`scripts/`, a `Makefile`
     or `justfile` target), and only then plain cargo: `cargo fmt --check`,
     `cargo clippy --locked --all-targets --all-features -- -D warnings`,
     `cargo test --locked`.
     Never invent a command.

3. **Check the plan against the contract before you commit it** (in its step
   "Write the plan": after the change validates, before the commit). Go through
   `openspec-plan-contract.md` section by section and confirm each artifact has what
   it asks for: every required section, in its order, nothing it forbids. Then check
   each path, type and test name against the conventions. `openspec validate` only
   checks the format; this check is what the next phases rely on.
