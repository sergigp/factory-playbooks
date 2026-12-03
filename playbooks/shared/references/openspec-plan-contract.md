# The plan's contract

The plan is an OpenSpec change named exactly like the task, in
`openspec/changes/<task>/` in the worktree. This file says what its artifacts must
contain. Planning writes them this way; building and verification depend on it.

It is stated here, and not in each project's `openspec/config.yaml`, so that every
project gets the same contract. A project's own rules add to it and cannot remove a
section.

Where this file says "the conventions", it means the conventions file the playbook
names: they decide file paths, the names of types and methods, the kinds of test and
how a test is named.

Be concise in every artifact: no narration, no rationale paragraphs unless a decision
is non-obvious and needs one sentence so that nobody "fixes" it later.

## specs

Specs describe observable behaviour: what a person, a client or another component
sees. Name commands and flags, routes, fields, error codes and config keys when they
are the contract; never internal type, file or function names.

## proposal.md

The sections OpenSpec's instruction asks for, plus:

- **`## Impact`**: keep its text list. Only when the change touches more than about
  three modules, add below it a Mermaid `flowchart LR` for the reviewer: the modules
  the change touches, grouped by layer in `subgraph`s, plus the unchanged callers of
  anything it changes (that is where side effects land). Mark nodes with these
  classes and leave untouched callers plain; at most about 15 nodes; give it a title
  as Mermaid frontmatter saying what it shows and the colour legend:

  ```
  classDef new fill:#d4f5d4,stroke:#2e7d32
  classDef changed fill:#fff1c2,stroke:#b58900
  classDef removed fill:#f8d4d4,stroke:#c62828,stroke-dasharray:4
  ```
- **`## Evidence`**: what the pull request must show for a reviewer to believe the
  change works (a terminal session, screenshots, a video, a diagram), or "None".
  Publishing produces it; planning only says what is needed.
- **`## Manual checks for the reviewer`**, only if there are any: what no tool an
  agent has can reach (a native OS control, a real device, a third-party client,
  visual judgement). Keep it as short as possible: anything an agent can drive (a
  page in a headless browser, an HTTP call, a CLI, a file it can read) is not a
  manual check, it is a task of `## Verification`. It is checked on the pull
  request's branch before merge, never after deploying, and it never blocks
  finishing the task. Publishing copies it into the pull request.

## design.md

Exactly these sections, in this order, and nothing else. The human is expected to
read only the first; the rest is the contract building and verification work from.

- **`## Review`**: always first, at most about ten lines, one sentence per item,
  never a paragraph:
  - each non-obvious decision, naming the alternative it discarded ("X, not Y");
  - new or changed public types and ports: names only;
  - storage, schema or public API changes, or "none";
  - out of scope;
  - assumptions: what was decided without asking, and each `defaulted` question;
  - risks;
  - last line: "Check: the test names in ## Test Plan are the behaviour contract;
    review those and the verification report, not the prose below."
- **`## Diagrams`**: Mermaid, drawn from the sections below and adding nothing to
  them. Each diagram has its own condition, and only the ones whose condition holds
  are drawn; with none, the section is omitted:
  - a `classDiagram` of the new and changed types and their relationships, only when
    there are more than about three of them;
  - a `sequenceDiagram` of a flow in `## Call Stack`, with the parameters on the
    arrows and error paths as `alt` blocks, only for a flow with more than about four
    calls or with error paths that are hard to follow in the text;
  - a `stateDiagram-v2`, only when a status or lifecycle changes;
  - an `erDiagram`, only when stored tables change.

  Title each one as Mermaid frontmatter and start the section with "Colours: green =
  new, yellow = changed, red = removed, plain = unchanged." In class, state and ER
  diagrams, mark what the change adds, changes or removes with the `classDef` lines
  given for the proposal, repeated in the diagram; sequence diagrams take no colours.
  At most about 15 nodes per diagram; split one rather than grow it. The diagrams
  together should not be longer than the rest of the design.
- **`## Types & Signatures`**: code blocks with the new and changed types and method
  signatures only, no bodies. Start each block with its file path as a comment, the
  path chosen by the conventions. These paths are the declared scope of the change. A
  human should read them in seconds and say "right" or "wrong".
- **`## Call Stack`**: for each main flow, what calls what, top to bottom, with the
  parameters.
- **`## Test Plan`**: the ordered list of tests, each one a test name in the
  conventions' naming and what it asserts. Three groups, in this order, leaving out
  an empty one:
  1. tests that enter through the application's entry point, from the happy path to
     the edge cases and errors;
  2. tests of real adapters, one group per adapter the change adds or changes;
  3. tests that enter below the entry point, only where the conventions allow them
     (pure logic too intricate to cover from the entry point, validation rules).

  One test is one build cycle. Tests that verification adds later are recorded in its
  findings, not here.

Keep it proportional. A change that adds no types, ports or flows has only
`## Review` and `## Test Plan`, and its `design.md` fits in well under 80 lines.
`## Review` and `## Test Plan` are never omitted. Whenever a section changes, update
`## Review` and `## Diagrams` in the same edit so they never disagree with it.

## tasks.md

A vertical slice built outside-in. Do not group tasks by layer. These sections, in
order, leaving out one that would be empty. The headings carry no numbers, so that
leaving one out leaves no hole:

1. **`## Walking skeleton`**: one task that creates every type and signature of
   `## Types & Signatures`, in the files it names, wired end to end (the entry point
   registered, the dependencies constructed), plus the fakes for new or changed
   ports and the test data builders of new or changed types, with a default for
   each new field, so existing tests still compile. Bodies return trivial fixed values, never a "not implemented" error. Done
   when the project builds and every existing test passes. No new behaviour and no
   new tests.
2. **`## Behaviour`**: one task per test of groups 1 and 3 of the Test Plan, in the
   same order: the test name and the behaviour it drives. A test of group 3 goes next
   to the behaviour it supports.
3. **`## Adapters`**: one task per adapter test of the Test Plan, grouped by adapter.
4. **`## Documentation`**: one task for the documentation the change needs (the
   README, help text), if any.
5. **`## Verification`**: one task for every suite the project has, the slow ones
   (end-to-end, smoke, contract) included, plus its build and lint; and, when the
   change can be observed from outside (a page, an API, a CLI, a file it writes),
   one task per behaviour to check against the real program, each saying how the
   agent drives it and the concrete evidence it asserts (what a page shows, the
   requests sent, a response, an output, a screenshot). The agent that builds does
   these checks itself.

Every check in the plan runs **in development, before merge**. Never "after
deploying", "in production", "on the real server", "in the logs of the live
instance", nor against a real third-party account: production comes after the work is
done, and a plan whose check waits for it can never be finished. A check that seems to
need production is reproduced in development, as close to it as the project allows:

- an external service (an API, a media server, an LLM) → the project's fake of it or
  a local fake server, a local instance (a container), or recorded responses as
  fixtures;
- real data or a specific case seen in production (a file, a stuck record) → a
  fixture that reproduces it, seeded through the public interface;
- the time something takes, or what happens later (a retry, a schedule) → a fake
  clock or a short configured interval;
- the deployed packaging (an image, a binary) → built and run locally.

When the project lacks what the check needs (a fake, a fixture, a seed script, a
config switch), building it is part of the plan: it gets its own tasks, before
`## Verification`. Only what no tool can reach goes to the reviewer (below), and it
still happens on the pull request's branch, never after deploying.

Every task must be one an agent can finish and tick. Nothing in `tasks.md` is for a
human: what only a human can check goes in the proposal's
`## Manual checks for the reviewer`. No task produces evidence for the pull request:
publishing does that.

## What the later phases check

- Building implements `tasks.md` in order: the walking skeleton, then one test per
  task.
- Verification compares the code with `## Types & Signatures` and `## Call Stack`,
  takes the declared scope from the path comments, and reads `## Test Plan` as the
  behaviour contract. A design without `## Test Plan`, or one that adds types, ports
  or flows without `## Types & Signatures` and `## Call Stack`, sends the task back
  to planning.
- Publishing reads the proposal's `## Evidence` and
  `## Manual checks for the reviewer`.
