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
- Three references, by a path relative to this file. Read each one whole, before the
  step that names it:
  - `../shared/references/openspec-plan-contract.md`: what the plan contains.
  - `../shared/references/tdd-cycle.md`: how each task is built.
  - `references/conventions.md`: how TypeScript code is laid out, named and tested.

  If a reference cannot be read, do not build from memory: that is a question for a
  human.

## Steps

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
   and `references/conventions.md` first. The first says how each task is built, when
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

6. **Checks against the real program.** Run them yourself, exactly as the task
   describes, and tick one only if you did what it says and saw the expected result.
   Never replace a check with an equivalent action and tick it. The plan's contract
   keeps human-only checks out of `tasks.md`; if you find one there, or a task asks
   you to produce evidence for the pull request, that is a plan gap in a plan that
   otherwise builds: finish the other tasks, then raise it as a question for a human
   with "move it to the proposal" as your recommendation.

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
  building: a plan gap.
- **An error or blocker you cannot resolve** (a missing credential, a service you
  cannot reach, a dependency that does not install): a question for a human, saying
  what you tried.
- **A reference of this playbook cannot be read**: a question for a human.

Documentation outside the task list (the README, for example) is in scope only when a
task or the proposal says so.
