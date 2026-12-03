# What the review passes look for

Two passes of a verification audit, for any language: correctness, and simplification
and efficiency. Both review the **patch** the playbook wrote to a file, and read the
surrounding code only to understand it. Neither changes code.

A finding is `{file, line_or_area, category, summary}`. Report only what you would
defend to the author: a short honest list, never a padded one. Style that a formatter
or the linter settles is not a finding in either pass.

## Correctness

`category: correctness`. A finding is a defect with a concrete trigger: given a
state, when something happens, then a wrong outcome. If you cannot name the trigger,
it is not a correctness finding.

For each changed function, follow its inputs to its outputs and effects, and look
for:

- **Wrong result**: inverted or incomplete condition, off-by-one, wrong operator or
  comparison, wrong default, a case of a union or an enum that is not handled, a
  value computed and never used, arguments in the wrong order.
- **Missing or empty input**: an absent value, an empty collection, an empty string,
  zero, a negative number, a value at a boundary, a duplicate.
- **Error paths**: an error swallowed or turned into a success, a failure that leaves
  half-written state, cleanup that does not run when a step fails, an error message
  or code that does not match what happened, a retry that repeats a side effect.
- **State and ordering**: a write before the check that should guard it, two writes
  that must both happen and are not grouped, a read of stale state after a write, an
  operation that is not idempotent and can run twice, a lifecycle transition from a
  state that should not allow it.
- **Concurrency and time**: a check followed by an act with something else able to
  run in between, a promise or task that is not awaited, shared mutable state, a
  timeout or a cancellation that is not handled, time zones, clocks that go
  backwards, durations in the wrong unit.
- **Boundaries with the outside**: input that is trusted without validation, a
  response whose shape is assumed, a query built from unescaped input, a path that
  can leave its directory, a secret written to a log or a response.
- **Data**: a stored format read differently from how it is written, a migration that
  does not handle existing rows, a mapping that drops or renames a field, loss of
  precision, truncation.
- **Callers**: an existing caller of a changed function that relied on the old
  behaviour, a changed signature or default whose other uses were not updated, a
  public contract (route, command, field, error code) changed without the plan
  saying so.
- **Tests that prove nothing**: an assertion that cannot fail, a test that never
  reaches the code it names, a test that asserts the implementation's own output
  back to itself. Report these as `test-gap`, not `correctness`.

Also fill, for each correctness finding, the fields the audit's risk assessment asks
for: the trigger, the likelihood, the impact, whether it heals by itself, and the
consequence.

## Simplification and efficiency

`category: simplification`. A finding is a change that leaves behaviour exactly as it
is and makes the code smaller, clearer or cheaper. If the change could alter
behaviour, it is not a simplification.

- **Reuse**: logic that duplicates a function, a type or a helper the project already
  has; the same block written twice in the patch; a hand-written version of what the
  standard library or a dependency already in use provides.
- **Dead weight**: code no path reaches, a parameter, field, variable or export
  nothing uses, a branch that can never be taken, a leftover of an earlier attempt,
  a commented-out block, a debug statement.
- **Indirection that buys nothing**: a wrapper that only forwards, an abstraction
  with one implementation and one caller that the conventions do not ask for, an
  option nobody passes, a layer that only renames.
- **Shape**: a deeply nested condition that early returns flatten, a boolean
  parameter that selects between two functions, a long function whose steps have
  names, a mutable accumulation that a transformation of the collection replaces,
  a name that says something other than what the thing is.
- **Efficiency**: a query or a call inside a loop that one call outside it replaces,
  the same value computed or fetched repeatedly, a whole collection loaded to read
  one element, sequential waits that are independent of each other, work done before
  a check that would skip it.
- **Comments**: a comment that repeats the code, or that describes how the code came
  to be instead of what it does.

Do not report as a simplification something the conventions ask for (their file
layout, their separation of layers, their deliberate deviations), or a type or
signature the design names.
