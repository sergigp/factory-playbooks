---
name: rust/audit
phase: verification
description: Audits a Rust change against its design contract, the conventions, correctness and test strength; fixes what is behaviour-preserving and leaves judgement calls to a human.
---

# rust/audit

**Goal: minimise the human's cognitive load.** Everything that can be fixed without
changing behaviour, and that tests protect, is fixed here. Only findings that need a
judgement call reach a human, each with a risk assessment that makes the decision
fast. Never pad the findings: an honest short list beats a thorough-looking one.

## Applies to

- Rust projects with a `Cargo.toml` at the root (a single crate or a workspace) and a
  committed `Cargo.lock`.
- Plans written by `rust/plan`: an OpenSpec change named after the task, whose
  `design.md` has `## Review` and `## Test Plan` always, and `## Types & Signatures`
  and `## Call Stack` when the change adds or changes types, ports or flows.

## Inputs

Beyond what every playbook receives:

- The change: `openspec status --change "<task>" --json`, then `proposal.md`,
  `design.md` and `tasks.md` from `artifactPaths.*.existingOutputPaths`.
- The findings already recorded for the task (`factory finding list <task> --json`).
  A finding still `plan-gap` is from an earlier round that sent the task back to
  planning: see step 1.
- Four references, by a path relative to this file. Read each one whole, before the
  step that names it:
  - `../shared/references/openspec-plan-contract.md`: what the plan must contain.
  - `references/rust.md`: the Rust conventions. When the change touches a TypeScript
    browser app in the repository, also `../typescript/references/typescript.md` and
    `../typescript/references/frontend.md` for that code.
  - `../shared/references/review-checklist.md`: what the correctness and the
    simplification passes look for.
  - `../shared/references/audit-findings.md`: lanes, risk assessment, the automatic
    fixes and how each finding is recorded.

  If a reference cannot be read, do not audit from memory: that is a question for a
  human.
- cargo-mutants (`cargo mutants --version` answers), for mutation testing. It is a
  tool of the machine, not a dependency of the project. If it is not installed, do
  not install it: skip pass e, apply no automatic fix (gate 1 cannot be checked) and
  record one `tests` finding, `medium`, `left`: "mutation testing not run:
  cargo-mutants is not installed".

## Steps

0. **Set up the toolchain, then run all tests.**
   - Restore an archived change first, as
     `../shared/references/openspec-plan-contract.md` says in "An archived change".
   - The toolchain is the one `rust-toolchain.toml` pins, if any. Build once with the
     lockfile frozen (`cargo build --locked --all-targets`).
   - **The checks** are the test, lint and build commands the factory's gate runs
     (`factory config --json` shows them; use them as declared), plus the format
     check (`cargo fmt --check`) and clippy with warnings denied
     (`cargo clippy --locked --all-targets --all-features -- -D warnings`) when the gate does
     not already run them, and the TypeScript app's typecheck and format check when
     the change touches it. Record these commands once: gate 4 and every later step
     reuse them.
   - Run all tests, the slow suites included: the end-to-end suite and the contract
     tests, through the project's script when it has one. A contract test that needs
     a credential the environment does not have is not run; when the change adds or
     changes one, record a `tests` finding, `low`, `left`, naming it. If a test
     fails, investigate. If it is an end-to-end or contract test, rerun it twice to
     rule out flakiness: a test that eventually passes is a `flaky-test` finding,
     `critical`, decide lane. If the tests stay red, record one `critical`
     `correctness` finding as `needs-decision` with what fails and why, and end:
     nothing is audited on a red suite.

1. **Check the contract exists**, before anything else that takes time. Read
   `../shared/references/openspec-plan-contract.md` first.
   - `design.md` has no `## Test Plan`, or it adds types, ports or flows and has no
     `## Types & Signatures` or `## Call Stack`: record a `no-contract` finding
     (`high`, `plan`, `plan-gap`) and **end the audit here**. Do not run the passes,
     do not fix anything, do not fabricate a contract comparison: the task goes back
     to planning, and whatever you did would be done again.
   - An earlier round left a finding as `plan-gap`: check whether the plan now closes
     it. If it does, it is settled (the phase skill marks it fixed) and the audit
     goes on. If it does not, end the audit: it is still a plan gap.
   - A contract written after the code, to match it, proves nothing by comparison. If
     the task's history shows the plan was revised after building, say so in the
     summary of any `contract` finding, and do not treat "the design names it" as a
     reason to leave a convention finding (gate 3) for something the first plan did
     not name.

2. **Determine the code in scope.**
   - The files `design.md` names (the path comments in `## Types & Signatures`, and
     any file its other sections name) are where the change was expected to land.
     They are a guide, not a limit: planning cannot list every file a change needs.
   - The diff range is the task's branch against the base branch:
     `git merge-base <base-branch> HEAD`, then `git diff <merge-base>...HEAD`.
   - The work is committed, so never rely on "the current diff", which is empty.
   - Write the diff **once** to a patch file in a temporary directory outside the
     repository (`git diff <merge-base>...HEAD > "$TMPDIR/<task>.patch"`). Every
     later step reads this file; nobody re-derives the range.
   - **A file the design does not name is not a finding by itself**, however many
     there are. Sort each one by what its change does:
     - It serves behaviour the plan describes (wiring in the composition root, a
       route or a task registered, a `mod` declaration, a migration, a fake, a test
       helper, a caller adapted to a changed signature, `Cargo.lock`, a refactor the
       change needed): no finding. List these files in one line of your summary, so
       the human sees them without having to decide anything.
     - It changes behaviour that no spec, `## Test Plan` entry or task describes
       (an unrelated feature, a fix of something else, a behaviour change in a
       module the task has nothing to do with): a `scope-drift` finding (decide
       lane), about that behaviour, not about the file.
   - A file the design names and the change never touched is not scope drift
     either: if a planned type or call is missing, pass a finds it as `contract`.

3. **Run the review passes.** Each returns findings as
   `{file, line_or_area, category, summary}`. Passes a and c also fill the risk
   fields of `../shared/references/audit-findings.md` (trigger, likelihood, impact,
   self_heals, consequence); `confidence` is set by step 4, never self-reported.

   **When you can start subagents and the patch is over about 150 changed lines of
   code and tests (the plan's markdown and `Cargo.lock` do not count):** start pass e
   as a background command first, then run passes a to d as separate subagents at
   once. Give each the task, the artifacts read above, the file scope, the **patch
   file path** and the absolute path of the reference its pass uses: the patch is the
   review target, they must not run git to rediscover it. Use these models and
   efforts when you can choose them:

   | pass | model | effort | why |
   |---|---|---|---|
   | a contract | sonnet | medium | mechanical comparison against design.md |
   | b convention | sonnet | high | a checklist against a long file; attention, not insight |
   | c correctness | opus | high | where bugs are found |
   | d simplify | sonnet | medium | noisy suggestions are filtered by the gates |
   | verify (step 4) | opus | high | the false-positive filter |
   | auto-test (step 5) | opus | default | tests must follow the strict testing conventions |
   | auto-fix (step 5) | sonnet | default | mechanical edits, gate 4 catches breakage |

   **Otherwise** (you cannot start subagents, or the patch is small): run pass e in
   the background and do passes a to d yourself, one after the other.

   a. **Contract-adherence**: compare the code's types, method signatures and call
      flow against `## Types & Signatures` and `## Call Stack`. Flag signatures that
      do not match, calls that do not happen, calls that happen but are not in the
      call stack, types, variants or fields missing or renamed. `category: contract`.

   b. **Convention-adherence**: read `references/rust.md` whole (and the TypeScript
      conventions for browser code the change touches) and check the changed files
      against it: layering and where each file lives; file naming (snake_case, one
      concept per file, no generic names, `<implementation>_<port>.rs` for
      repositories); fn ordering; the four-block layout of domain services; value
      objects with a validating constructor and the shared `ValidationError`;
      immutable entity transitions and their names; use-case error enums in
      `errors.rs`; ports returning `anyhow::Result` with entities; handlers that
      extract only their services, return typed results and map each error variant
      with no catch-all; blocking work off the async runtime; flat response DTOs; the
      testing rules (where a test enters and where it lives, real persistence,
      hand-written fakes, no mocking crate, whole-value asserts, `it_should_…` names,
      module layout); functional style. The list of deliberate deviations is never a
      finding. `category: convention`.

   c. **Correctness**: read `../shared/references/review-checklist.md` and review the
      patch for bugs with its correctness list. Also flag what the compiler was told
      not to check, or cannot: `unsafe`; an `#[allow(...)]` the patch adds; `unwrap()`,
      `expect()` or indexing on a value that can fail at runtime in non-test code; a
      `Result` discarded with `let _ =` or `.ok()`; an `as` cast between numbers that
      can truncate or change sign; a `_` arm on one of our own enums; `todo!`,
      `unimplemented!` or `dbg!` left in; blocking I/O or a synchronous service call
      on an async task without the project's blocking helper; a `std::sync::Mutex`
      guard held across `.await`. `category: correctness`.

   d. **Simplification and efficiency**: review the patch with the simplification
      list of `../shared/references/review-checklist.md`, plus what is particular to
      Rust: a `clone()` that a borrow or a move replaces, a `collect()` into a `Vec`
      only to iterate it again, a manual loop an iterator adaptor replaces, a `match`
      that `?`, `map` or `ok_or_else` replaces. Review only: nothing is applied here,
      step 5 owns that. `category: simplification`.

   e. **Test strength (mutation testing)**, as a background command, not a subagent:

      ```bash
      cargo mutants --in-diff "$TMPDIR/<task>.patch" --jobs <cores/2> \
        --output "$TMPDIR/<task>-mutants"
      ```

      - `--in-diff` restricts mutants to the lines of the patch, which is the whole
        point: never run it on the whole crate. cargo-mutants skips test code by
        itself.
      - If the patch changes no non-test `.rs` code (it only deletes, or only touches
        tests, docs or the plan), do not run it. Record nothing; every automatic fix
        then fails gate 1 for lack of a coverage map.
      - In a workspace, run it from the workspace root with `--workspace`. When the
        project runs its tests with nextest, add `--test-tool nextest`.
      - It builds in its own copy of the tree, so it does not contend with the
        passes for the build lock. `--output` keeps its report outside the worktree;
        leave nothing of it in the repository, and never add `#[mutants::skip]` to
        hide a survivor.
      - Read `"$TMPDIR/<task>-mutants/mutants.out/missed.txt"`: each line is a
        surviving mutant, a finding with the function and the mutation.
        `category: test-gap`. Timeouts and unviable mutants are not findings. Keep
        the full list: step 5 uses it as the coverage map.

4. **Dedup, route, assess and verify.** Read
   `../shared/references/audit-findings.md` whole and do its sections 1 to 3: merge
   duplicates, route every finding to a lane, risk-assess the decide lane, and verify
   each decide finding above `low` with a fresh view.

5. **Execute the automatic lanes**, as section 4 of
   `../shared/references/audit-findings.md` says: auto-test first, then auto-fix
   behind its four gates. What is specific to Rust:
   - Added tests follow the testing rules of `references/rust.md`: an acceptance test
     through the handler, subscriber or task by default, in the adapter's `tests.rs`
     or `#[cfg(test)] mod tests`, named `it_should_<behaviour>[_if_<condition>]`. For
     browser code, a component test as `frontend.md` says.
   - Gate 3's list of deliberate deviations is the one at the end of
     `references/rust.md` (and of `frontend.md` for browser code).
   - Gate 4's checks are the ones recorded in step 0: tests (architecture tests
     included), clippy with warnings denied, the format check and the build. Run
     `cargo fmt` after each edit; a format change is never a finding.
   - An automatic fix never adds or removes a dependency or a feature, and never
     touches `Cargo.lock`.

6. **Record every finding that survived**, as section 5 of
   `../shared/references/audit-findings.md` says.

## Results

Every finding that survived is recorded with `factory finding add`, with the
severity, category and status that `../shared/references/audit-findings.md` gives for
its lane; the added tests and the applied fixes are committed. In short:

| Finding | Status |
|---|---|
| Convention or simplification, applied | `fixed` |
| Convention or simplification, stopped at a gate | `left` |
| Test gap, test added | `fixed` |
| Test gap that cannot be closed within the conventions | `needs-decision` |
| Behaviour finding, `medium` or above | `needs-decision` |
| Behaviour finding, `low`, or a defect the change did not introduce | `left` |
| The plan is not usable as a contract | `plan-gap` |

When the task comes back with findings a human decided to fix (`to-fix`), apply them
as the last section of that reference says, without running the passes again.

## When to stop for a human

- The tests stay red at step 0.
- Any finding recorded as `needs-decision`.
- A check in gate 4 that fails before any automatic fix was applied: the branch
  arrived broken, which building's gate should have caught.
- A reference of this playbook cannot be read.

A `plan-gap` finding ends the audit at once and the phase as a plan gap (step 1).
This playbook never edits `design.md`, `tasks.md` or the specs.
