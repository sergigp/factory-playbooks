# Building a plan task by task

How the tasks of `tasks.md` are built, for any language: one walking skeleton, then
one red-green-refactor cycle per behaviour. The playbook that sent you here says what a
valid red is in its language, which commands run the tests, and which conventions the
code follows.

## The walking skeleton task

Create only the structure and wiring the task describes: every type and signature of
the design's `## Types & Signatures`, in the files it names, wired end to end (what
the design leaves out, such as an entry point's handler and its request and response
types, you create as the conventions say), plus
the fakes for new or changed ports and the test data builders of new or changed
types.

- No real logic yet, even if it looks trivial. Bodies return trivial fixed values,
  never a "not implemented" error.
- A schema or a type is a declaration, not a body: create it whole, as the design
  gives it, validation rules included. The tests of those rules then pass at once,
  which is expected.
- No new tests and no new behaviour.
- Done when the project builds and every existing test passes.
- If building it shows that the design's types, signatures or call stack are wrong,
  correct the design as "When the plan turns out wrong" of the plan's contract
  says. It is a plan gap only when what the program does would change.

## What a behaviour is

One thing the program does that someone outside it can observe and name: an action
or an input and its outcome, with the variations of that outcome (the edge cases,
the errors). "Create a channel" is a behaviour; "reject a channel with no name" is
one of its tests; a layer, a type or a function is neither. It is what a task of
`## Behaviour` names, with the tests below it.

It is also the unit of work: its tests are written, seen failing and made to pass
together, the suite runs once per behaviour and not once per test, and it ends in
one commit.

## Each behaviour or adapter task is exactly one red-green-refactor cycle

In this order:

1. **Red**: write only the tests the task names, all of them, following the testing
   conventions. Run them and confirm each one fails **on an assertion**. A failure
   of another kind (the code does not compile, the test crashes before asserting) is
   not a valid red: add the stub the test needs and run it again.

   A test that passes at once covers behaviour that already exists: keep it as a
   regression test. If all of them do, skip green and refactor, and tick the task.
2. **Green**: the smallest change to production code that makes these tests pass. No
   behaviour that no failing test requires yet; later tasks drive it. Run the tests
   this step requires (below): everything passes.
3. **Refactor**: clean up only the code this cycle touched, without changing
   behaviour. Run the same tests again. Skip it if nothing needs cleaning.

Never write production logic before a failing test that requires it, and never a
test of another task in this cycle.

## An end-to-end task

A task of `## End to end` adds one test to the project's end-to-end suite, or a step
to an existing one, following that suite's own layout and helpers. The behaviour it
crosses is already built, so it is expected to pass at once. If it fails, it found
what the fast tests could not see (wiring, the build, the real browser): that failing
test is the red, and the fix is the smallest change that makes it pass.

## Which tests run when

The project's suites are of two speeds: the **fast suite** (unit, component and
integration tests, seconds to a few minutes) and the **slow suites** (end-to-end,
smoke, contract: anything that starts the real program or a browser, or calls a real
service). The playbook says which commands are which.

| When | Run |
|---|---|
| Every cycle, at red | Only the tests the task names. |
| Every cycle, at green and again at refactor | The whole fast suite. Plus the cycle's own tests when they are slow ones. |
| At the end of each section of `tasks.md` (the skeleton, the behaviours, each adapter group) | The slow specs that exercise what the section changed: the routes, screens, commands or adapters it touched, each on its own (a file path or a filter), never the whole slow suite. None exist yet: nothing more to run. |
| At the end of the build | Nothing more. The factory's gate runs every suite, slow ones included, when you report done; a failure comes back to you as a failed gate. |

A failure is fixed in the step where it shows up, before going on: never carry a
red suite into the next cycle or section. A slow test that fails, passes on a rerun
and fails again with no change of yours is flaky: say so in the summary, with its
name; do not disable it.

## Ticks and commits

- Before starting a task, confirm that the checkbox at its source path and line still
  matches its description.
- Tick a task (`- [ ]` to `- [x]`) only when its behaviour is fully implemented,
  never when it is partial or deferred.
- End every task with a commit, in the repository's commit convention
  (`git log --oneline -20` shows it).
- The tick goes in the same commit as the work: never a commit that only ticks a box.
  A task with nothing to commit but its tick (a check you ran) is ticked in the next
  commit, or in one last commit for the remaining ticks.
- Every commit builds and passes the fast suite. The run at green, or at refactor
  when there was one, is the proof: do not run the tests again to commit, and never
  the slow suites for a commit. The lint is only required to pass at the
  end: a skeleton with fixed-value bodies leaves parameters and cases unused until
  the tasks that use them, so intermediate commits may fail it. Do not silence those
  warnings; the later tasks remove them.

## What to report when you finish

Tests that passed at once, only when they are many: more than about a quarter of the
tests the build added, not counting the tests of a schema's rules and the end-to-end
tests, which are expected to. That many is a sign that code was written before its
test: say how many, and name them. A few is normal and is not reported.
