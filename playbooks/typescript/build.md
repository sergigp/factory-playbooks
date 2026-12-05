---
name: typescript/build
phase: building
description: Implements an approved OpenSpec change in a TypeScript project, task by task: a walking skeleton, then one red-green-refactor cycle per test, following the TypeScript conventions.
---

# typescript/build

## Applies to

- TypeScript projects with a `package.json` and npm, pnpm, yarn or bun.
- Plans written by `typescript/plan`: an OpenSpec change named after the task, in
  `openspec/changes/<task>/` in the worktree, that follows the plan's contract.

## Inputs

Beyond what every playbook receives:

- `openspec instructions apply --change "<task>" --json`: the context files to read
  and the task list with each task's source path and line. If the project's
  `openspec/config.yaml` adds apply guidance of its own, follow what is a fact about
  the project (which script runs which suite, what must never be touched). Where it
  disagrees with this playbook on how to work, or tells you to ask, pause, push or
  open a pull request, this playbook wins.
- Five references, by a path relative to this file. Read each one whole, before the
  step that names it:
  - `../shared/references/rebase-on-base.md`: bringing the branch up to date.
  - `../shared/references/plan-still-applies.md`: checking the plan after the rebase.
  - `../shared/references/openspec-plan-contract.md`: what the plan contains.
  - `../shared/references/tdd-cycle.md`: how each task is built.
  - `references/typescript.md`: the TypeScript conventions common to every side,
    plus `references/backend.md` for server code and `references/frontend.md` for
    browser code: read the ones for the code the change touches.

  If a reference cannot be read, do not build from memory: that is a question for a
  human.

## Steps

0. **Rebase, and check the plan still applies.** The plan may have waited in
   `ready to build` while the base branch moved. Before anything else:
   - Keep the old base (`../shared/references/plan-still-applies.md` step 1), then
     follow `../shared/references/rebase-on-base.md` steps 1 to 6. At its step 6 run
     only the build, test and lint commands: the building checks cannot pass yet. Do
     not push: publishing does it.
   - Then follow `../shared/references/plan-still-applies.md`. A plan that no longer
     applies ends the phase as a plan gap.

1. **Get the apply instructions** and read every context file they list (proposal,
   specs, design, tasks). If the instructions report the change as blocked or an
   artifact as missing, that is a plan gap: end with it. Read
   `../shared/references/openspec-plan-contract.md` to know what each section of the
   plan is for.

2. **Set up the toolchain.**
   - The package manager comes from the lockfile: `pnpm-lock.yaml` is pnpm,
     `yarn.lock` is yarn, `bun.lock` or `bun.lockb` is bun, otherwise npm. Its binary
     runner `<x>` is `pnpm exec`, `yarn`, `bunx` or `npx`. Never `npm exec` without
     `--`: npm takes the flags for itself.
   - A new worktree has no `node_modules`. Install with the lockfile frozen
     (`pnpm install --frozen-lockfile`, `npm ci`, `yarn install --immutable`,
     `bun install --frozen-lockfile`).
   - The commands are the ones the factory's gate runs (`factory config --json` shows
     them), plus the scripts of `package.json` the gate does not run: typecheck,
     format check. A missing typecheck script falls back to `<x> tsc --noEmit`. Use
     them as declared, not variants of your own.
   - **Sort the test commands by speed** for the cadence of `tdd-cycle.md`: the fast
     suite is the unit runner (Vitest, Jest); the slow suites are the ones that start
     the program, a browser or a real service (Playwright, `e2e`, `smoke`, `contract`
     scripts or folders). Find how to run one slow spec on its own (a file path or a
     `--grep` for Playwright).

3. **When the task has been built before.** The apply instructions do nothing when
   every task is ticked, so a second pass must add its tasks first, then get the
   apply instructions again.
   - **After the plan was revised** (the note starts with `plan revised after:`): the
     plan changed since the code was written. Compare what the plan says now with
     what was built: `git log` shows the commits that touched
     `openspec/changes/<task>/` after the last code commit, and `git diff` what they
     changed. For each difference in behaviour, types or tests, add an unticked task
     in a new section `Plan revision <n>`. If the revision only documents what is
     already built, there is nothing to add: say so when you finish, and do not make
     an empty commit.

4. **After a failed gate**: `failed_checks` in the status lists the checks that
   failed last time. Fix those first.

5. **Implement the pending tasks in order.** Read `../shared/references/tdd-cycle.md`
   and the conventions first. The first says how each task is built, when
   it is ticked and committed; the second, how the code and the tests are written.
   Each change is minimal and scoped to its task. What is specific to TypeScript:
   - **A valid red fails on an `expect`.** A type error, a failed import, or an
     exception thrown because the code under test does not exist yet is not a valid
     red. Vitest and similar runners do not typecheck, so a test may run while the
     project does not compile: add the stub, make the typecheck pass, and run the
     test again.
   - **Skeleton bodies return fixed values of the declared type**: an empty array,
     `undefined` for an optional, `Result.ok(...)` with a fixed value. Never
     `throw new Error('not implemented')`.
   - **Do not silence the compiler or the linter**: no `any`, no `as` cast to force a
     type, no `@ts-ignore` or `@ts-expect-error`, no `eslint-disable`, no parameter
     renamed with `_` only to pass the lint, no `it.skip` or `it.only`. The unused
     parameters of a skeleton disappear when the later tasks use them.
   - **Every commit typechecks and passes the tests.** Run the typecheck with the
     suite: the test runner alone does not prove the code compiles.
   - **Dependencies**: add a package only when the design names it, with the package
     manager and the lockfile committed in the same commit. A package the task needs
     and the design does not name is a plan gap.
   - **Generated or migrated things** (a database migration, generated types): create
     them with the project's own script when it has one, never by hand.

6. **Check the change against the real program yourself.** Every task of
   `## Verification` that checks behaviour is yours: find a way to do it, run it
   exactly as the task describes, and tick it only if you did what it says and saw
   the expected result. Never replace a check with an easier equivalent and tick it.
   How, by what the change touches:

   - **Start the program isolated**: with the project's own run command
     (`factory config --json` `[commands]`, else the `dev` or `start` script), on a
     free port, with fresh data of its own (a temporary database file or data
     directory, through the environment variables or flags the project reads). Never
     against the developer's data or a shared port. Wait until it answers before
     going on.
   - **Seed through the public interface** (the HTTP API, the CLI), not by writing
     to the database, so the check also proves those paths work.
   - **An API**: call it (`curl`, a short script) and assert the status and the
     whole body, and what a follow-up read returns.
   - **A page**: drive it in a headless browser with Playwright from a short
     throwaway script in a temporary directory (use the project's Playwright when it
     has one; otherwise `<x> playwright` from a temporary install, never added to
     the project). Act as a person (click, type, by role and label), and assert what
     the page shows, the requests it sent (`page.waitForRequest`), and save a
     screenshot as evidence. Check the console for errors.
   - **A CLI or a file the program writes**: run it, assert its output and exit code,
     and read the file.
   - **Clean up**: stop what you started and delete the temporary data and scripts.
     Nothing of the check is committed, unless the task asks for a new slow spec.

   Only when no tool you have can reach a check (a native OS control, a real device,
   a third-party client, visual judgement), and you have tried: leave it unticked,
   finish every other task, then raise it as a question for a human saying what you
   tried, with "move it to the proposal's manual checks" as your recommendation. A
   check you cannot run because of the environment (a port, a missing browser
   binary) is a blocker to fix first, not a manual check.

   A task that checks in production, after deploying or against a real third-party
   account is a plan gap: never leave it pending for later. If you can reproduce it
   in development as the plan's contract says (a fake, a fixture, a fake clock), do
   that and tick it: this is the one case where you check something other than what
   the task says, and your summary names the task and what you ran instead.
   Otherwise end with the plan gap.

7. **Run the checks** the factory's gate will run: `factory gate <task>` runs them
   all without moving the task. Also run what the project's CI runs and the gate does
   not: the typecheck and the format check are the usual ones. Fix what fails, in the
   code and never in the configuration of the check.

8. **Leave nothing uncommitted.** Do not push and do not open a pull request:
   publishing does both.

## Results

The work is complete when every task is ticked, the checks pass and everything is
committed. When you finish, list every test that passed at once, as
`../shared/references/tdd-cycle.md` asks.

## When to stop for a human

- **A task is unclear, or two readings are both reasonable**: a question for a human,
  with the readings as options and your recommendation.
- **A task needs work beyond what the specs and tasks describe**, or you are tempted
  to drop, narrow, defer or accept an exception to specified behaviour to get
  through: a plan gap. Never narrow it silently and never work around it.
- **The design's types, signatures or call stack turn out to be wrong** while
  building: a plan gap, unless the difference is only in how the type is written.
  Then correct it yourself: a `readonly`, a generic parameter or its constraint, a type
  import, an inferred type the design wrote out by hand. The names, the data that goes in and comes
  out, the errors and the call stack stay as designed. Correct the block in
  `design.md`'s `## Types & Signatures` in the same commit as the code, so the
  contract stays true, and list each correction in your summary. In doubt, it is a
  plan gap.
- **An error or blocker you cannot resolve** (a missing credential, a service you
  cannot reach, a dependency that does not install): a question for a human, saying
  what you tried.
- **A reference of this playbook cannot be read**: a question for a human.

Documentation outside the task list (the README, for example) is in scope only when a
task or the proposal says so.
