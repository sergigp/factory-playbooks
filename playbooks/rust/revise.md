---
name: rust/revise
phase: revise
description: Answers what happened to a published Rust pull request. It rebases it, fixes red CI, and answers review comments, then reports the pull request's risk again.
---

# rust/revise

## Applies to

- Rust projects with a `Cargo.toml` at the root (a single crate or a workspace) and a
  committed `Cargo.lock`.
- Tasks in `revise`.

## Inputs

References, by a path relative to this file. Read each one whole before you follow
it. If one cannot be read, do not work from memory: that is a question for a human.

- `../shared/references/revise-round.md`: the round, with its inputs, steps, results
  and when to stop.
- `../shared/references/rebase-on-base.md`: for `rebase`.
- `references/rust.md`. When the round touches a TypeScript browser app in the
  repository, also `../typescript/references/typescript.md` and
  `../typescript/references/frontend.md` for that code.

## Steps

Follow `../shared/references/revise-round.md`. What is specific to Rust:

- The toolchain and the checks are the ones of "Set up the toolchain" in `build.md`.
- A behaviour change gets a test at the level `references/rust.md` gives for that
  code, written before the fix.
- No `#[allow(...)]`, `unwrap()` or `todo!()` added to get through a check.

## Results

As `../shared/references/revise-round.md` says.

## When to stop for a human

As `../shared/references/revise-round.md` says.
