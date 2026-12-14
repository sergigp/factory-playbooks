# factory-playbooks

The playbooks library of the [factory](https://github.com/sergigp/factory): how one
kind of project does the work of each phase. The factory knows phases, gates and
outcomes; it knows nothing about TypeScript, OpenSpec or GitHub. These files do.

What a playbook is, what it receives and the rules it follows are in the factory's
`docs/playbooks.md`.

## Layout

```
playbooks/                          # each set linked into ~/.factory/playbooks
  typescript/                       # a set: the playbooks of one kind of project
    plan.md                         # planning
    build.md                        # building
    audit.md                        # verification
    revise.md                       # revise
    references/
      typescript.md                 # conventions common to backend and frontend
      backend.md                    # servers, CLIs, workers: layers, domain, persistence
      frontend.md                   # browser apps: components, server state, UI tests
  rust/
    plan.md                         # planning
    build.md                        # building
    audit.md                        # verification
    revise.md                       # revise
    references/
      rust.md                       # layers, domain, ports, handlers, tests, persistence
  shared/                           # what several sets use
    publish.md                      # publishing
    references/
      rebase-on-base.md             # rebasing and resolving conflicts
      plan-still-applies.md         # checking a plan against what landed since
      revise-round.md               # the steps of a revise round
      openspec-planning-rounds.md   # the procedure of a planning round
      openspec-plan-contract.md     # what each artifact of the plan must contain
      tdd-cycle.md                  # walking skeleton, one red-green-refactor per task
      review-checklist.md           # what the correctness and simplification passes look for
      audit-findings.md             # lanes, risk assessment, automatic fixes, recording
      pull-request-template.md      # the body of a pull request
      pull-request-evidence.md      # producing, laying out and attaching evidence
```

| Playbook | Phase | Reads |
|---|---|---|
| `typescript/plan` | planning | planning rounds, plan contract, conventions |
| `typescript/build` | building | rebase on base, plan still applies, plan contract, TDD cycle, conventions, audit findings (cheap fixes) |
| `typescript/audit` | verification | plan contract, conventions, review checklist, audit findings |
| `rust/plan` | planning | planning rounds, plan contract, conventions |
| `rust/build` | building | rebase on base, plan still applies, plan contract, TDD cycle, conventions, audit findings (cheap fixes) |
| `rust/audit` | verification | plan contract, conventions, review checklist, audit findings |
| `typescript/revise` | revise | revise round, rebase on base, conventions |
| `rust/revise` | revise | revise round, rebase on base, conventions |
| `shared/publish` | publishing | rebase on base, pull request template, pull request evidence |

The three playbooks of a set agree on the plan format: an OpenSpec change named after
the task, shaped by `openspec-plan-contract.md`.

## Install

Needs [GNU Stow](https://www.gnu.org/software/stow/) (`brew install stow`):

```bash
make install     # links each set into ~/.factory/playbooks
make uninstall   # removes the links
```

Each set is linked as a whole directory, so new files in a set show up at once; run
`make install` again after adding a set. A playbook reaches its references by a path
relative to its own file, so never link single files.

## Configure a TypeScript project

In the project's config (`factory init` shows where it is). The example is for pnpm;
use the project's own package manager and scripts.

```toml
[planning]
playbook = "typescript/plan"
plan = "openspec/changes/{task}"

[planning.checks]
"plan validates" = "openspec validate {task} --type change --no-interactive"
"design has the contract" = "grep -q '^## Review' openspec/changes/{task}/design.md && grep -q '^## Test Plan' openspec/changes/{task}/design.md"

[building]
playbook = "typescript/build"

[building.checks]
"all tasks ticked" = "test -f openspec/changes/{task}/tasks.md && ! grep -Eq '^[[:space:]]*[-*] \\[ \\]' openspec/changes/{task}/tasks.md"
"typecheck" = "pnpm typecheck"
"format" = "pnpm exec prettier --check ."

[verification]
playbook = "typescript/audit"

[verification.checks]
"typecheck" = "pnpm typecheck"
"format" = "pnpm exec prettier --check ."

[publishing]
playbook = "shared/publish"
checks = { "ci green" = "gh pr checks {task}" }

[revise]
playbook = "typescript/revise"
checks = { "typecheck" = "pnpm typecheck", "format" = "pnpm exec prettier --check ." }

[review]
auto_merge = "low"                   # never, low, medium or high: the highest complexity merged alone
human_paths = ["migrations/**"]      # a pull request that touches these always waits for a person
human_checks = {}                    # commands that, when they fail, make it wait for a person

[merging]
method = "squash"

[commands]
build = "pnpm build"
test = "pnpm test"
lint = "pnpm lint"
```

- **After publishing** (needs the review, revise and merging phases of the factory):
  the factory watches the pull request. A rebase, red CI or review comments send it
  to `revise`; when it is ready it merges it. `auto_merge` decides which pull
  requests merge alone: up to that complexity, and never one that touches
  `human_paths`, fails a `human_checks` command, has deploy steps, needs a manual
  rollback or had a finding a person had to decide. Those wait for a person's
  approval. Working alone, `"high"` merges everything else without review.
- **The checks are part of the set.** The factory knows no plan format: "the plan
  validates", "the design has the contract" and "all tasks ticked" are only checked
  because the project declares them. Without them a plan with no test plan is
  approved and built, and fails in verification.
- **`[commands]` takes `build`, `test` and `lint` only**, so the typecheck and the
  format check are declared as checks of building and of verification, the two
  phases that commit code. Make the gate run whatever CI runs.
- **Allowed tools.** An agent may run the program of every declared command and
  check (`pnpm` here), which also covers `pnpm install` and `pnpm exec stryker`. With
  npm, add `Bash(npx *)` to `allowed_tools`: `npx` is not the program of any declared
  command.
- **Mutation testing** needs `@stryker-mutator/core` and the runner for the project's
  test framework in the project's dev dependencies. Without it the audit still runs,
  applies no automatic fix and says so in a finding.
- **`openspec/config.yaml`** only needs what is specific to the project, in
  `context`: which script runs which suite, what must never be touched. The plan's
  contract and the way of building are in the playbooks; rules there that repeat them
  can go.

## Configure a Rust project

The same shape as TypeScript. Use the project's own scripts when it has them (a
`scripts/run-tests.sh`, a `Makefile` or `justfile` target), so the gate runs what CI
runs.

```toml
[planning]
playbook = "rust/plan"
plan = "openspec/changes/{task}"

[planning.checks]
"plan validates" = "openspec validate {task} --type change --no-interactive"
"design has the contract" = "grep -q '^## Review' openspec/changes/{task}/design.md && grep -q '^## Test Plan' openspec/changes/{task}/design.md"

[building]
playbook = "rust/build"

[building.checks]
"all tasks ticked" = "test -f openspec/changes/{task}/tasks.md && ! grep -Eq '^[[:space:]]*[-*] \\[ \\]' openspec/changes/{task}/tasks.md"
"format" = "cargo fmt --check"

[verification]
playbook = "rust/audit"

[verification.checks]
"format" = "cargo fmt --check"

[publishing]
playbook = "shared/publish"
checks = { "ci green" = "gh pr checks {task}" }

[revise]
playbook = "rust/revise"
checks = { "format" = "cargo fmt --check" }

[review]
auto_merge = "low"                   # never, low, medium or high: the highest complexity merged alone
human_paths = ["migrations/**"]      # a pull request that touches these always waits for a person
human_checks = {}                    # commands that, when they fail, make it wait for a person

[merging]
method = "squash"

[commands]
build = "cargo build --locked --all-targets"
test = "cargo test --locked"
lint = "cargo clippy --locked --all-targets --all-features -- -D warnings"
```

- **The format check is a check of building and of verification**, as in TypeScript:
  `[commands]` takes `build`, `test` and `lint` only.
- **Allowed tools.** `cargo` covers `cargo add`, `cargo fmt` and `cargo mutants`.
  When the commands run a script instead of cargo, add `Bash(cargo *)` to
  `allowed_tools`.
- **Subagents and cheaper models in verification.** The audit runs its passes as
  subagents, each on the model its table names (sonnet for the mechanical passes,
  opus where bugs are found), only when its agent may start them. The default
  `allowed_tools` do not let it, so it does every pass itself on the phase's model.
  To turn them on, give verification its own list with `"Agent"` in it; a phase's
  list replaces `[agent]`'s, so repeat the rest:

  ```toml
  [verification.agent]
  allowed_tools = ["Read", "Edit", "Write", "Glob", "Grep", "Agent",
                   "Bash(git *)", "Bash(gh *)", "Bash(factory *)", "Bash(openspec *)"]
  ```

  The blunt alternative is `model = "sonnet"` in `[verification.agent]`: the whole
  audit runs on it, the correctness pass included.
- **Mutation testing** needs [cargo-mutants](https://mutants.rs) on the machine
  (`cargo install --locked cargo-mutants`), not in the project. Without it the audit
  still runs, applies no automatic fix and says so in a finding.
- **Contract tests** against real third parties are `#[ignore]`d and run by the
  project's script; the audit runs them when their credentials are in the
  environment.
- **A TypeScript web UI in the same repository** follows
  `typescript/references/typescript.md` and `frontend.md`: the Rust playbooks name
  them for that code. Add its typecheck and format check to the checks of building
  and verification.
- **`openspec/config.yaml`** only needs what is specific to the project, in
  `context`: which script runs which suite, what must never be touched. Rules that
  repeat the plan's contract, the TDD cycle or the conventions (a `rust-architect`
  skill, for example) can go: the playbooks carry them.

## Conventions of this library

- **A playbook is a file at the root of a set**, with a frontmatter (`name`, `phase`,
  `description`) and the sections `Applies to`, `Inputs`, `Steps`, `Results` and
  `When to stop for a human`. It is declared as `<set>/<file name>`.
- **Everything else is a reference**, under `references/`. A reference is content
  that more than one playbook needs, or that would bury a playbook's steps. It has no
  frontmatter, and the factory never reads it.
- **Self-contained.** A playbook depends on no skill, no slash command and no file
  outside this library. It may rely on the stock `openspec` CLI and on the project's
  own scripts.
- **One place for each thing.** What is true for any language goes in
  `shared/references/`; what is true for one language goes in that set's
  `references/`; a playbook keeps its steps and what is specific to its phase.
- **References are named where they are needed**: listed under `Inputs`, and named
  again in the step that uses them ("Read `…` whole before…"), by a path relative to
  the playbook's own file.
- **One level.** A reference never sends the reader to another reference: the
  playbook names every file to read.
- **A reference that cannot be read** ends the phase with a question for a human. A
  playbook never works from memory instead.
- **A set may name another set's references** for code in that set's language (the
  Rust playbooks name the TypeScript frontend conventions for a web UI). It never
  copies them.
- **A shared reference names no language.** It says "the conventions" and "the
  checks"; the playbook says which ones.

## Adding a set

1. Create `playbooks/<language>/` with `plan.md`, `build.md` and `audit.md`, and
   its conventions under `references/` (one file, or a common one plus one per side).
2. Reuse the shared references. Keep in the playbooks only what the language changes:
   the toolchain, what a valid red is, the mutation tool, the names of tests.
3. Publishing is `shared/publish` unless the set needs its own.
4. Add the set to the tables above, with the config it needs.
5. Run `make install` to link it.
