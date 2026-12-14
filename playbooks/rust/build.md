---
name: rust/build
phase: building
description: Implements an approved OpenSpec change in a Rust project, task by task, as a walking skeleton, then one red-green-refactor cycle per behaviour, following the Rust conventions.
---

# rust/build

## Applies to

- Rust projects with a `Cargo.toml` at the root (a single crate or a workspace) and a
  committed `Cargo.lock`.
- Plans written by `rust/plan`: an OpenSpec change named after the task, in
  `openspec/changes/<task>/` in the worktree, that follows the plan's contract.

## Inputs

Beyond what every playbook receives:

- `openspec instructions apply --change "<task>" --json`: the context files to read
  and the task list with each task's source path and line. If the project's
  `openspec/config.yaml` adds apply guidance of its own, follow what is a fact about
  the project (which script runs which suite, what must never be touched). Where it
  disagrees with this playbook on how to work, or tells you to ask, pause, push or
  open a pull request, this playbook wins.
- References, by a path relative to this file. Read each one whole, before the
  step that names it:
  - `../shared/references/plan-still-applies.md`: rebasing and checking the plan,
    with `../shared/references/rebase-on-base.md`.
  - `../shared/references/openspec-plan-contract.md`: what the plan contains.
  - `../shared/references/tdd-cycle.md`: how each task is built.
  - `../shared/references/audit-findings.md`, section 4 only: what counts as a cheap
    fix, for the self-review of step 7.
  - `references/rust.md`: the Rust conventions. When the change touches a TypeScript
    browser app in the repository, also `../typescript/references/typescript.md` and
    `../typescript/references/frontend.md` for that code.

  If a reference cannot be read, do not build from memory: that is a question for a
  human.

## Steps

0. **Rebase, and check the plan still applies**, before anything else: follow
   `../shared/references/plan-still-applies.md`.

1. **Get the apply instructions** and read every context file they list (proposal,
   specs, design, tasks). If the instructions report the change as blocked or an
   artifact as missing, that is a plan gap: end with it. Read
   `../shared/references/openspec-plan-contract.md` to know what each section of the
   plan is for.

2. **Set up the toolchain.**
   - The toolchain is the one `rust-toolchain.toml` (or `rust-toolchain`) pins, if
     the repository has one; `rustup` installs it on first use. Never change the pin.
   - Build once with the lockfile frozen (`cargo build --locked --all-targets`): it
     fetches the dependencies and compiles the tests, and a first build in a new
     worktree is the slow one.
   - The commands are the ones the factory's gate runs (`factory config --json` shows
     them), plus what the project's CI runs that the gate does not: the format check
     (`cargo fmt --check`) and clippy with warnings denied
     (`cargo clippy --locked --all-targets --all-features -- -D warnings`) are the usual
     ones.
     When the project has a script that runs its suites (`scripts/`, a `Makefile` or
     `justfile` target), use it as declared, not variants of your own.
   - **Sort the test commands by speed** for the cadence of `tdd-cycle.md`: the fast
     suite is `cargo test --locked` (or `cargo nextest run --locked` when the project
     uses nextest),
     which skips `#[ignore]`d tests; the slow suites are the contract tests (the
     `#[ignore]`d modules the project's script runs by name), the end-to-end suite,
     and anything that builds an image or starts the program. Find how to run one test
     on its own (`cargo test <module path>::<name> -- --exact`, or the e2e runner's
     file or `--grep` filter).
   - When a TypeScript browser app is in the repository and the change touches it,
     set up its toolchain too: the package manager its lockfile names, installed
     frozen, its typecheck and tests in the fast suite.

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
   and the conventions first. The first says how each task is built, when it is
   ticked and committed; the second, how the code and the tests are written. Each
   change is minimal and scoped to its task. What is specific to Rust:
   - **A valid red fails on an assertion**: an `assert!`, `assert_eq!` or
     `assert!(matches!(..))` that does not hold. A compile error is not a valid red, and
     neither is a panic before the assertion: `todo!()`, an `unwrap()` on a stub's
     error, an index out of bounds. Add the stub that makes the test compile and reach
     its assertion, and run it again.
   - **Skeleton bodies return fixed values of the declared type**: `Ok(())`,
     `Vec::new()`, `None`, `Ok(Widget { .. })` with fixed fields, a fixed response.
     Never `todo!()`, `unimplemented!()` or `panic!`. A value object's constructor
     and an error enum are declarations: create them whole, as the design gives them.
   - **Do not silence the compiler or the linter**: no `#[allow(...)]`, no parameter
     or binding of a skeleton body renamed with `_` only to pass a warning (a
     parameter a fake or a trait implementation never uses is `_name` as usual), no
     `#[ignore]` except a
     contract test where the conventions put it, no `let _ =` discarding a `Result`.
     A skeleton's unused parameters and dead-code warnings disappear when the later
     tasks use them; clippy is only required to pass at the end.
   - **Every commit compiles and passes the fast suite**, never more: `tdd-cycle.md`
     says which tests run when, and the cycle's last run is the proof. `cargo test`
     compiles the test targets too, so no separate build is needed. Run `cargo fmt`
     before each commit.
   - **Dependencies**: add a crate, or a feature of one, with `cargo add`, and commit `Cargo.toml` and `Cargo.lock` in the same
     commit. A crate the task needs and the design does not name: add it when it
     is the obvious, widely used one for the job, with a `Decided while building`
     line in the design's `## Review`; with more than one reasonable choice, it is a
     question for a human. A dev-dependency the tests need is fine.
   - **Generated or migrated things** (a migration, a query cache such as sqlx's
     `.sqlx/`, generated code): create them with the project's own mechanism or
     script, never by hand. Never edit a migration that is already on the base
     branch: add a new one.
   - **Architecture tests**: when the project has them, they run in the fast suite. A
     red one means the code breaks a written convention: fix the code, never the test
     or its baseline.

6. **Check the change against the real program yourself.** Every task of
   `## Verification` that checks behaviour is yours: find a way to do it, run it
   exactly as the task describes, and tick it only if you did what it says and saw
   the expected result. Never replace a check with an easier equivalent and tick it.
   How, by what the change touches:

   - **Start the program isolated**: with the project's own run command or script
     (`factory config --json` `[commands]`, a `scripts/run-local.sh`, else
     `cargo run --` with the binary's flags), on a free port, with fresh data of its
     own (a temporary database file or data directory, through the environment
     variables or flags the program reads). Never against the developer's data or a
     shared port. Wait until it answers before going on.
   - **Seed through the public interface** (the HTTP API, the CLI), not by writing
     to the database, so the check also proves those paths work.
   - **An API**: call it (`curl`, a short script) and assert the status and the
     whole body, and what a follow-up read returns.
   - **A page** the program serves: drive it in a headless browser with Playwright
     from a short throwaway script in a temporary directory (use the project's
     Playwright when it has one; otherwise a temporary install, never added to the
     project). Act as a person (click, type, by role and label), and assert what the
     page shows, the requests it sent, and save a screenshot as evidence. Check the
     console for errors.
   - **A CLI or a file the program writes**: run the built binary, assert its output
     and exit code, and read the file.
   - **Something that happens later** (a scheduled task, a retry, a subscriber): use
     the configuration the program has for short intervals, or the project's fake of
     the external service, as the plan says; never wait for the real schedule.
   - **Clean up**: stop what you started and delete the temporary data and scripts.
     Nothing of the check is committed, unless the task asks for a new slow test.

   Only when no tool you have can reach a check (a native OS control, a real device,
   a third-party client, visual judgement), and you have tried: leave it unticked,
   finish every other task, then raise it as a question for a human saying what you
   tried, with "move it to the proposal's manual checks" as your recommendation. A
   check you cannot run because of the environment (a port, a missing browser binary,
   a tool the program shells out to) is a blocker to fix first, not a manual check.

   A task that checks in production, after deploying or against a real third-party
   account is a plan gap: never leave it pending for later. If you can reproduce it
   in development as the plan's contract says (a fake, a fixture, a fake clock), do
   that and tick it: this is the one case where you check something other than what
   the task says, and your summary names the task and what you ran instead.
   Otherwise end with the plan gap.

7. **Review your own patch** before reporting, so verification gets a clean branch.
   Write the patch once (`git diff $(git merge-base <base-branch> HEAD)...HEAD`) and
   check it twice:
   - **Against the conventions**: the same files you read for step 5
     (`references/rust.md`, plus the TypeScript ones when the patch has browser code),
     rule by rule, the testing rules included. Fix what breaks a rule when the fix is
     cheap, as section 4 of `../shared/references/audit-findings.md` defines it:
     inside the patch, small, no ripple, not a decision. Leave the rest to
     verification. This is a check of your own work, not a refactoring pass.
   - **Against `## Test Plan`**: every entry has its test in the patch, testing what
     the entry says. A missing or weaker one is written now, as one more
     red-green cycle of `../shared/references/tdd-cycle.md`.

   Run the fast suite once after the fixes and commit them.

8. **Run what the gate does not**: what the project's CI runs and the factory's gate
   does not, usually the format check (`cargo fmt --check`) and clippy with warnings
   denied. Fix what fails, in the code and never in the configuration of the check. Do
   not run `factory gate` or the whole slow suites yourself: the gate runs the build,
   every suite and the lint when you report done, and a failure comes back to you as a
   failed gate (step 4).

9. **Leave nothing uncommitted.** Do not push and do not open a pull request:
   publishing does both.

## Results

The work is complete when every task is ticked, the checks pass and everything is
committed. When you finish, report the tests that passed at once only if they are
many, as `../shared/references/tdd-cycle.md` says.

## When to stop for a human

- **A task is unclear, or two readings are both reasonable**: a question for a human,
  with the readings as options and your recommendation.
- **A task needs work beyond what the specs and tasks describe**, or you are tempted
  to drop, narrow, defer or accept an exception to specified behaviour to get
  through: a plan gap. Never narrow it silently and never work around it.
- **The design's types, signatures or call stack turn out to be wrong** while
  building: correct them yourself, as "When the plan turns out wrong" of the plan's
  contract says, when the specs and the `## Test Plan` still hold. A difference
  only in how a type is written (a borrow where the design has an owned value or the
  reverse, a lifetime, a derive, a trait bound, a generic where the design has
  `impl Trait`) needs no `Decided while building` line. It is
  a plan gap only when the correction changes what the program does.
- **A spec scenario or a test of `## Test Plan` pins an incidental detail** (a
  message's wording, an order, a default nobody decided) that the code reasonably
  does another way: correct the plan yourself, with a `Decided while building`
  line, as the plan's contract says. A binding detail, or one you are unsure about,
  is a plan gap.
- **An error or blocker you cannot resolve** (a missing credential, a service you
  cannot reach, a crate that does not build, a toolchain that does not install): a
  question for a human, saying what you tried.
- **A reference of this playbook cannot be read**: a question for a human.

Documentation outside the task list (the README, for example) is in scope only when a
task or the proposal says so.
