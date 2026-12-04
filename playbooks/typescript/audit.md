---
name: typescript/audit
phase: verification
description: Audits a TypeScript change against its design contract, the conventions, correctness and test strength; fixes what is behaviour-preserving and leaves judgement calls to a human.
---

# typescript/audit

**Goal: minimise the human's cognitive load.** Everything that can be fixed without
changing behaviour, and that tests protect, is fixed here. Only findings that need a
judgement call reach a human, each with a risk assessment that makes the decision
fast. Never pad the findings: an honest short list beats a thorough-looking one.

## Applies to

- TypeScript projects with a `package.json` and npm, pnpm, yarn or bun.
- Plans written by `typescript/plan`: an OpenSpec change named after the task, whose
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
  - `references/typescript.md`: the TypeScript conventions common to every side,
    plus `references/backend.md` for server code and `references/frontend.md` for
    browser code: read the ones for the code the change touches.
  - `../shared/references/review-checklist.md`: what the correctness and the
    simplification passes look for.
  - `../shared/references/audit-findings.md`: lanes, risk assessment, the automatic
    fixes and how each finding is recorded.

  If a reference cannot be read, do not audit from memory: that is a question for a
  human.
- StrykerJS (`@stryker-mutator/core` in the project's dependencies), for mutation
  testing. If it is not installed, do not install it: skip pass e, apply no automatic
  fix (gate 1 cannot be checked) and record one `tests` finding, `medium`, `left`:
  "mutation testing not run: StrykerJS is not installed".

## Steps

0. **Set up the toolchain, then run all tests.**
   - Restore an archived change first, as
     `../shared/references/openspec-plan-contract.md` says in "An archived change".
   - The package manager comes from the lockfile: `pnpm-lock.yaml` is pnpm,
     `yarn.lock` is yarn, `bun.lock` or `bun.lockb` is bun, otherwise npm. Its binary
     runner `<x>` is `pnpm exec`, `yarn`, `bunx` or `npx`. Never `npm exec` without
     `--`: npm takes the flags for itself.
   - If `node_modules` is missing, install with the lockfile frozen
     (`pnpm install --frozen-lockfile`, `npm ci`, `yarn install --immutable`,
     `bun install --frozen-lockfile`).
   - **The checks** are the test, lint and build commands the factory's gate runs
     (`factory config --json` shows them; use them as declared), plus the typecheck
     and the format check from the scripts of `package.json`. A missing typecheck
     script falls back to `<x> tsc --noEmit`. Record these commands once: gate 4 and
     every later step reuse them.
   - Run all tests, including smoke or end-to-end suites if the project has them. If
     a test fails, investigate. If it is a smoke test, rerun it twice to rule out
     flakiness: a test that eventually passes is a `flaky-test` finding, `critical`,
     decide lane. If the tests stay red, record one `critical` `correctness` finding
     as `needs-decision` with what fails and why, and end: nothing is audited on a
     red suite.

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
       route or screen registered, a migration, a fake, a builder, a test helper,
       styles, a caller adapted to a changed signature, a refactor the change
       needed): no finding. List these files in one line of your summary, so the
       human sees them without having to decide anything.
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
   code and tests (the plan's markdown does not count):** start pass e as a
   background command first, then run passes a to d as separate subagents at once.
   Give each the task, the artifacts read above, the file scope, the **patch file
   path** and the absolute path of the reference its pass uses: the patch is the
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
      call stack, types missing or renamed. `category: contract`.

   b. **Convention-adherence**: read `references/typescript.md` whole, and
      `backend.md` or `frontend.md` for the side each changed file is on, and check
      the changed files against them. Backend: layering; file naming (kebab-case, one concept per
      file, no barrels or generic names); export ordering; the interface and factory
      layout of domain services; value objects as schemas; immutable entity
      transitions; `Result` for domain errors and thrown exceptions for
      infrastructure failures; port and repository conventions; the shape of route
      handlers; the testing rules (where a test enters, real persistence, hand-written
      fakes, no mocking library, whole-value asserts, test naming); functional style.
      Frontend: where fetching and server state live; logic out of components;
      accessible names; component tests that fake only the network and find
      elements as a person does. Zod at every boundary, on both sides. The lists of
      deliberate deviations are never a finding. `category: convention`.

   c. **Correctness**: read `../shared/references/review-checklist.md` and review the
      patch for bugs with its correctness list. Also flag what the compiler was told
      not to check: `any`, a forcing `as` cast, a non-null `!`, `@ts-ignore` or
      `@ts-expect-error` in non-test code, and a promise that is neither awaited nor
      returned. `category: correctness`.

   d. **Simplification and efficiency**: review the patch with the simplification
      list of `../shared/references/review-checklist.md`. Review only: nothing is
      applied here, step 5 owns that. `category: simplification`.

   e. **Test strength (mutation testing)**, as a background command, not a subagent:

      ```bash
      <x> stryker run --mutate <patterns> --concurrency <cores/2> --reporters clear-text,json
      ```

      - Build `<patterns>` from the patch hunks: one `path.ts:start-end` entry per
        range of added lines, comma-separated, for non-test `.ts` and `.tsx` files
        only (skip `*.test.ts`, `*.spec.ts` and smoke or end-to-end directories).
        Restricting mutants to the lines of the patch is the whole point: never run
        it on the whole project.
      - If `<patterns>` is empty (the patch only deletes, or only touches tests), do
        not run Stryker: an empty `--mutate` falls back to the whole project. Record
        nothing; every automatic fix then fails gate 1 for lack of a coverage map.
      - In a workspace, run it in each package that has changed files, with the
        patterns relative to that package.
      - Copy the JSON report (`reports/mutation/mutation.json`, unless the project's
        Stryker config says otherwise) to `"$TMPDIR/<task>-mutants.json"` and read it
        from there. Do not commit the report, and leave nothing of it in the
        worktree.
      - Each mutant with status `Survived` or `NoCoverage` is a finding with the
        function and the mutation. `category: test-gap`. Keep the full list: step 5
        uses it as the coverage map.

4. **Dedup, route, assess and verify.** Read
   `../shared/references/audit-findings.md` whole and do its sections 1 to 3: merge
   duplicates, route every finding to a lane, risk-assess the decide lane, and verify
   each decide finding above `low` with a fresh view.

5. **Execute the automatic lanes**, as section 4 of
   `../shared/references/audit-findings.md` says: auto-test first, then auto-fix
   behind its four gates. What is specific to TypeScript:
   - Added tests follow the testing rules of the conventions for their side: an
     acceptance test through the adapter by default on the backend, a component
     test through the screen by default on the frontend, named
     `it('should <behaviour>[ if <condition>]')`.
   - Gate 3's lists of deliberate deviations are the ones at the end of
     `references/backend.md` and `references/frontend.md`.
   - Gate 4's checks are the ones recorded in step 0: tests, typecheck, lint, format
     check and build.
   - An automatic fix never adds or removes a dependency.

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
