---
name: typescript/revise
phase: revise
description: Answers what happened to a published TypeScript pull request. It rebases it, fixes red CI, and answers review comments, then reports the pull request's risk again.
---

# typescript/revise

## Applies to

- TypeScript projects with a `package.json` and npm, pnpm, yarn or bun.
- Tasks in `revise`.

## Inputs

References, by a path relative to this file. Read each one whole before you follow
it. If one cannot be read, do not work from memory: that is a question for a human.

- `../shared/references/revise-round.md`: the round, with its inputs, steps, results
  and when to stop.
- `../shared/references/rebase-on-base.md`: for `rebase`.
- `references/typescript.md`, plus `references/backend.md` for server code and
  `references/frontend.md` for browser code: read the ones for the code the round
  touches.

## Steps

Follow `../shared/references/revise-round.md`. What is specific to TypeScript:

- The toolchain and the checks are the ones of "Set up the toolchain" in `build.md`.
- A behaviour change gets an acceptance test through the adapter on the backend, or a
  component test through the screen on the frontend, named
  `it('should <behaviour>[ if <condition>]')`.
- Do not silence the compiler or the linter, as `build.md` says.

## Results

As `../shared/references/revise-round.md` says.

## When to stop for a human

As `../shared/references/revise-round.md` says.
