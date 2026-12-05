---
name: rust/revise
phase: revise
description: Answers what happened to a published Rust pull request: rebases it, fixes red CI, and answers review comments, then reports the pull request's risk again.
---

# rust/revise

## Applies to

- Rust projects with a `Cargo.toml` at the root (a single crate or a workspace) and a
  committed `Cargo.lock`.
- Tasks in `revise`: the pull request is open and the factory sent it back from
  review with one or more reasons (`rebase`, `ci`, `comments`).

## Inputs

Beyond what every playbook receives:

- `factory instructions <task>`: the round's reasons and, for `comments`, each
  comment with its id.
- Three references, by a path relative to this file. Read each one whole, before the
  step that names it:
  - `../shared/references/revise-round.md`: the steps of the round.
  - `../shared/references/rebase-on-base.md`: for `rebase`.
  - `references/rust.md`. When the round touches a TypeScript browser app in the
    repository, also `../typescript/references/typescript.md` and
    `../typescript/references/frontend.md` for that code.

  If a reference cannot be read, do not work from memory: that is a question for a
  human.

## Steps

1. **Set up the toolchain** as `build.md` step 2 says, and record the checks.

2. **Do the round** as `../shared/references/revise-round.md` says. What is specific
   to Rust:
   - A behaviour change gets a test at the level `references/rust.md` gives for that
     code, written before the fix.
   - No `#[allow(...)]`, `unwrap()` or `todo!()` added to get through a check.
   - Gate and CI checks are the ones of step 1.

## Results

Every reason of the round is answered: the branch is up to date, CI is green, and each
comment has an outcome recorded with `factory comment` and an answer in its thread.
The pull request's body describes its current state, and the report carries its risk.

## When to stop for a human

- Any comment with outcome `question`.
- A rebase conflict where both sides cannot be kept.
- A CI failure you cannot reproduce, or whose cause is outside the change.
- A reference of this playbook cannot be read.
