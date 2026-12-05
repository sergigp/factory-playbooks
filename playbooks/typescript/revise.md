---
name: typescript/revise
phase: revise
description: Answers what happened to a published TypeScript pull request: rebases it, fixes red CI, and answers review comments, then reports the pull request's risk again.
---

# typescript/revise

## Applies to

- TypeScript projects with a `package.json` and npm, pnpm, yarn or bun.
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
  - `references/typescript.md`, plus `references/backend.md` for server code and
    `references/frontend.md` for browser code: read the ones for the code the round
    touches.

  If a reference cannot be read, do not work from memory: that is a question for a
  human.

## Steps

1. **Set up the toolchain** as `build.md` step 2 says, and record the checks.

2. **Do the round** as `../shared/references/revise-round.md` says. What is specific
   to TypeScript:
   - A behaviour change gets an acceptance test through the adapter on the backend,
     or a component test through the screen on the frontend, named
     `it('should <behaviour>[ if <condition>]')`.
   - Do not silence the compiler or the linter, as `build.md` step 5 says.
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
