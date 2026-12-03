# TypeScript conventions

How TypeScript code is laid out, named and tested, on every side of a project.
Planning uses them to choose file paths, names and the kinds of test; building
follows them; verification checks the changed files against them.

This file holds what is common. Two more files add the rules of each side, and a
change follows the ones for the code it touches:

- `backend.md`: servers, CLIs, workers (layers, domain, ports, persistence).
- `frontend.md`: browser apps (components, server state, UI tests).

How these files apply:

- **The repository wins.** Where the repository already follows a different
  convention consistently (how tests are named, where files live), follow the
  repository. That is not a deviation to fix.
- **Decided libraries are not examples.** Zod for parsing and Vitest for tests are
  decisions: use them in every project. Every other library these files name
  (Hono, `better-result`, Kysely, SQLite, React, TanStack Query, Testing Library,
  fast-check) is an example: in a project with other libraries, apply the same rule
  with what the project uses, and never add a library only because a file names it.
- **Apply what fits the size of the project.** A single-file program has no layers,
  and their absence is not a problem.

# Code

## Files and names

- Files are kebab-case, named after the single type or concept they hold
  (`user.ts` holds `User`, `user-id.ts` holds `UserId`, `video-grid.tsx` holds
  `VideoGrid`). Types and components are PascalCase, functions camelCase.
- No generic file names: not `types.ts`, `utils.ts`, `helpers.ts`, `ports.ts`,
  `value-objects.ts`. The exceptions each side names (an aggregate's `errors.ts`)
  are the only ones.
- No barrel `index.ts` files re-exporting a folder: import from the concrete file.
- **Export ordering**: supporting types and constants, then the exported interface
  or type, then the exported function(s) or component, then private module-level
  helpers. Helpers go after the exported code they support, not before.

## Parsing: Zod at every boundary

Data that enters the program is parsed with a Zod schema where it enters, and the
code inside works with the inferred type: HTTP requests and responses, stored rows
that are not typed by the query builder, environment variables, files, browser
storage, messages. Never cast external data (`as T`, `JSON.parse(...) as T`). A
schema is the one place its validation rules live; a type is inferred from its
schema (`z.infer`), not written next to it.

## Style

- As functional as possible: `map`/`filter`/`flatMap`/`reduce` and the immutable
  variants (`toSorted`, `toReversed`) over imperative loops; spread over mutation;
  `const` everywhere; `readonly` on data types where practical.
- Model alternatives with discriminated unions and let the compiler enforce
  exhaustiveness (a `never` check in the `default` branch).
- Optional values are `T | undefined` (with `strict` and
  `noUncheckedIndexedAccess`), never `null` in our own types, never a custom
  `Option`. `null` appears only where an external format has it, and is turned into
  `undefined` when parsed where that does not lose meaning.
- Libraries over frameworks: no DI container; wiring is by hand in the composition
  root.

# Tests

- **Tests are classified by where they enter the code**, not by what they fake.
  Each side lists its kinds. The goal is to couple tests to behaviour, not to
  implementation, so code can be refactored without breaking them.
- **Colocated**: `video-grid.test.tsx` next to `video-grid.tsx`. Shared test
  helpers live in one test-support folder of the package. A top-level `tests/` only
  when a project independently justifies it.
- **Naming**: `it('should <behaviour>[ if <condition>]')`, short enough to read at a
  glance. Drop the `if …` part when there is no meaningful precondition.
  - Name the behaviour, not the mechanics: no status codes, event or type names,
    CSS classes or lists of side effects. The asserts carry those details.
  - Happy path is the verb: `it('should create a channel')`.
  - Errors use *fail*: `it('should fail to create if path missing')`.
  - Tolerated no-ops use *skip* or *ignore*: `it('should skip if playlist is gone')`.
  - When one file covers several operations, keep the operation in the name.
- **Module layout**: imports, then every test, then the file's helpers.
- **Data from a valid default**: test data is built from a builder with a complete,
  valid default, overridden with spread (`aVideo({ watched: true })`). The builder
  is typed by the schema's inferred type, so it breaks when the schema changes.
- **Whole-value asserts**: compare a value with a complete expected object in one
  `toEqual`, never field by field, never `length` alone.
- **Hand-written fakes, no module mocking**: no `vi.mock` of our own modules, no
  mocking library. Each side says which one boundary is faked and how.
- **Deterministic**: a fake clock for time, no real network, no sleeps. Wait for an
  outcome, never for a duration. fast-check failures print their seed; pin it only
  while reproducing.
- **End-to-end tests** (a Playwright suite in `smoke-tests/` or `e2e-tests/`) run
  against the real program and are the only tests that prove everything works
  together, so every user flow has its happy path there. They are slow, so that is
  all they hold: the test pyramid stands, and edge cases, errors and validation are
  tested in the fast suite. They follow the suite's own layout and helpers, not the
  rules above.
