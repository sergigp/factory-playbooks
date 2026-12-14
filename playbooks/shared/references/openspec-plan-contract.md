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

**Pin only what binds.** A scenario states the outcome that matters. An exact form (a
message's wording, a label, the order of fields or lines, a default value) goes in
only when it binds, as "When the plan turns out wrong" says: a human decided it, or
something outside the change depends on it. Otherwise describe it ("an error naming
the missing field") or give it as an example ("for example `name is required`").
Every detail written as exact is one that building and verification must hold to.

## proposal.md

The sections OpenSpec's instruction asks for, without `## Impact` (the design's
`## Types & Signatures` already says where the change lands), plus:

- **`## Complexity`**: one line, `**Level:** low / medium / high · <what makes it
  so>`: an estimate of how hard the pull request will be to review. It tells
  whoever approves the plan whether the change is likely to merge alone. Publishing
  states the final level.
- **`## Evidence`**: what the pull request must show for a reviewer to believe the
  change works (a terminal session, screenshots, a video, a diagram), or "None".
  Publishing produces it; planning only says what is needed.
- **`## Manual checks for the reviewer`**: normally absent. You verify the change
  yourself: whatever a tool can drive (a page in a headless browser, an HTTP call, a
  CLI, a file) is a task of `## Verification`, and when the tool, the fake or the
  fixture is missing, building it is part of the plan. Only what is still out of
  reach after that (a native OS control, a real device, visual judgement) goes here,
  each with one line saying why no tool reaches it. It is checked on the pull
  request's branch before merge and never blocks finishing the task. Publishing
  copies it into the pull request.

## design.md

Exactly these sections, in this order; a section the project's own rules ask for
goes after them, and nothing else is added. The human is expected to
read only the first; the rest is the contract building and verification work from.

- **`## Review`**: always first, at most about ten lines, one sentence per item,
  never a paragraph:
  - the change in one sentence, then one concrete example of it: what someone runs
    or does, and what they get now;
  - each non-obvious decision, naming the alternative it discarded ("X, not Y");
  - new or changed public types and ports: names only;
  - storage, schema or public API changes, or "none";
  - out of scope;
  - assumptions: what was decided without asking, and each `defaulted` question;
  - risks;
  - last line: "Check: the test names in ## Test Plan are the behaviour contract;
    review those and the verification report, not the prose below."
- **`## Diagrams`**: Mermaid, drawn from the sections below and adding nothing to
  them. Their only job is to save the human reading: draw one only when it is
  faster to read than the text it stands for. Each has its own condition; with none
  drawn, the section is omitted:
  - a `classDiagram` of the new and changed types and their relationships, only when
    there are more than about three of them;
  - a `stateDiagram-v2` (Mermaid's state machine: the states and the transitions
    between them), only when a status or lifecycle changes;
  - an `erDiagram`, only when stored tables change.

  Title each one as Mermaid frontmatter and start the section with "Colours: green =
  new, yellow = changed, red = removed, plain = unchanged." Mark what the change
  adds, changes or removes with these classes, repeated in each diagram. Never leave
  out `color:#000`: without it a dark theme draws white text on the light fills.

  ```
  classDef new fill:#d4f5d4,stroke:#2e7d32,color:#000
  classDef changed fill:#fff1c2,stroke:#b58900,color:#000
  classDef removed fill:#f8d4d4,stroke:#c62828,stroke-dasharray:4,color:#000
  ```

  Set no other colour and no theme: whatever renders the diagram keeps the rest
  readable. At most about 15 nodes per diagram; split one rather than grow it. The
  diagrams together should not be longer than the rest of the design.
- **`## Types & Signatures`**: code blocks with the types and signatures that shape
  the change, no bodies: the ones the playbook lists, and no others. It is not an
  inventory of everything the change creates: what the specs already fix or the
  conventions derive is left to building. Start each block with its file path as a
  comment, the path chosen by the conventions. These paths say where the change is
  expected to land: a guide for building and verification, not a limit, and not a
  list of every file touched. A human should read them in seconds and say "right"
  or "wrong".
- **`## Call Stack`**: for each main flow, what calls what, top to bottom, with the
  parameters.
- **`## Test Plan`**: the ordered list of tests, each one a test name in the
  conventions' naming and what it asserts. Four groups, in this order, leaving out
  an empty one:
  1. tests that enter through the application's entry point, listed by behaviour:
     one line naming each behaviour (one thing the change does that a user would
     name), and below it its tests, from the happy path to the edge cases and
     errors. More than about six tests under one behaviour: split it;
  2. tests of real adapters, one group per adapter the change adds or changes;
  3. tests that enter below the entry point, only where the conventions allow them
     (pure logic too intricate to cover from the entry point, validation rules),
     each saying which behaviour of group 1 it supports;
  4. end-to-end tests, in the project's end-to-end suite, against the real program:
     the only tests that prove the pieces work together. Every user flow the change
     adds or changes gets its happy path here, as a new test or as a step added to
     the existing test of that flow. They are slow, so nothing else goes here: edge
     cases, errors and validation stay in groups 1 to 3. A project with no
     end-to-end suite has no group 4; do not plan a new suite unless the task asks.

  What a test asserts follows the same rule as the specs: the outcome, never a form
  nobody decided.

  One behaviour is one build cycle: its tests are written together, seen failing
  together and made to pass together. Tests that verification adds later are recorded in its
  findings, not here.

Keep it proportional. A change that adds no types, ports or flows has only
`## Review` and `## Test Plan`, and its `design.md` fits in well under 80 lines.
`## Review` and `## Test Plan` are never omitted. Whenever a section changes, update
`## Review` and `## Diagrams` in the same edit so they never disagree with it.

## tasks.md

A vertical slice built outside-in. Do not group tasks by layer. These sections, in
order, leaving out one that would be empty. The headings carry no numbers, so that
leaving one out leaves no hole. Every task is a checkbox line (`- [ ] <task>`), also
without a number: a line with no checkbox is not tracked.

1. **`## Walking skeleton`**: one task that creates every type and signature of
   `## Types & Signatures`, in the files it names, and whatever the conventions need
   around them to wire it end to end (the entry point registered, the dependencies
   constructed), plus the fakes for new or changed
   ports and the test data builders of new or changed types, with a default for
   each new field, so existing tests still compile. Bodies return trivial fixed
   values, never a "not implemented" error; a schema is a declaration, not a body,
   and is created whole, so the tests of its rules pass at once. Done
   when the project builds and every existing test passes. No new behaviour and no
   new tests.
2. **`## Behaviour`**: one task per behaviour of group 1 of the Test Plan, in the
   Test Plan's order: the behaviour, and below it the names of its tests, with the
   tests of group 3 that support it.
3. **`## Adapters`**: one task per adapter, naming its tests of the Test Plan.
4. **`## End to end`**: one task per test of group 4 of the Test Plan. It comes after
   the behaviour it crosses is built, so the test is expected to pass at once.
5. **`## Documentation`**: one task for the documentation the change needs (the
   README, help text), if any.
6. **`## Verification`**: a single task that runs every suite the project has, the
   slow ones (end-to-end, smoke, contract) included, plus its build and lint; and, when the
   change can be observed from outside (a page, an API, a CLI, a file it writes),
   one task per behaviour to check against the real program, each saying how the
   agent drives it and the concrete evidence it asserts (what a page shows, the
   requests sent, a response, an output, a screenshot). The agent that builds does
   these checks itself. What an end-to-end test of the plan already asserts needs
   no check of its own here.

**Test it yourself, before merge.** Every task is one an agent can finish and tick
in development: nothing waits for a deploy, production, a live log or a real
third-party account, and nothing in `tasks.md` is for a human. What seems to need
production is reproduced locally: a fake or a local instance of the external
service, a fixture for the real data, a fake clock or a short interval for time,
the image or binary built and run locally. When the project lacks the fake, the
fixture or the switch, building it is part of the plan: its own tasks, before
`## Verification`. Only what no tool can reach goes to the proposal's
`## Manual checks for the reviewer`. No task produces evidence for the pull
request: publishing does that.

## What the later phases check

- Building implements `tasks.md` in order: the walking skeleton, then one behaviour
  per task.
- Verification compares the code with `## Types & Signatures` and `## Call Stack`,
  takes the path comments as a guide to where the change lands (a file outside them
  is only a finding when it changes behaviour nobody planned), and reads `## Test Plan` as the
  behaviour contract: its outcomes, not its incidental details. It reads the
  `Decided while building` lines first: a deviation they record, whose reason holds,
  is not a finding. A design without `## Test Plan`, or one that adds types, ports
  or flows without `## Types & Signatures` and `## Call Stack`, sends the task back
  to planning.
- Publishing reads the proposal's `## Complexity`, `## Evidence` and
  `## Manual checks for the reviewer`.

## When the plan turns out wrong

Building and verification find the plan wrong in three ways, and only one of them
sends the task back to planning. What tells them apart is whether the detail binds:

- **Binding**: what a human decided (the brief, an answered question, a comment);
  the outcome each spec scenario and each test of `## Test Plan` names; and what
  something outside the change depends on (a public API, a stored format, a command
  or a flag another program uses).
- **Incidental**: what planning chose on its own and nothing depends on: the wording
  of a message or a label, the order of fields or lines, an internal name, a default
  value, an example.

The three ways:

1. **What the program should do is open**: a binding outcome cannot be true as
   written, behaviour is needed that no spec describes, or the plan no longer
   applies to the base branch. That is a **plan gap**: stop, the task goes back to
   planning and a human decides. Never decide it yourself and never build around it.
2. **Only the how is off**: the specs and the `## Test Plan` still hold, but
   `## Types & Signatures` or `## Call Stack` is wrong or incomplete (a signature, a
   name, a missing type, a call in another place, a dependency nobody named). That
   is **not** a plan gap.
3. **Only an incidental detail is off**: a spec scenario or a test of
   `## Test Plan` pins a form the code reasonably does another way, and the outcome
   still holds (the error says "missing name", not "name is required"; the list is
   sorted by date and nothing asked for another order). That is **not** a plan gap
   either.

For 2 and 3, correct the plan yourself, in the same commit as the code: `design.md`,
or the scenario in the change's specs and the test's line in `## Test Plan`. Add one
line to `## Review`: `Decided while building: <X, not Y, and why>` (`Decided in
verification: …` there). These lines are the record of every deviation from the
plan: verification reads them before comparing, and publishing lists them in the pull
request. Never change a binding detail this way, never change what a test asserts
in substance, and never touch a ticked task.

In doubt whether a detail binds, it does: it is a plan gap.
