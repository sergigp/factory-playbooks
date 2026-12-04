# Rust conventions

How Rust code is laid out, named and tested. Planning uses them to choose file paths,
names and the kinds of test; building follows them; verification checks the changed
files against them.

How this file applies:

- **The repository wins.** Where the repository already follows a different
  convention consistently (how tests are named, where files live), follow the
  repository. That is not a deviation to fix.
- **Decided crates are not examples.** `anyhow` for infrastructure failures and
  `serde` for wire types are decisions: use them in every project. Every other crate
  this file names (axum, tokio, rusqlite, reqwest, clap, mockito, tempfile,
  testcontainers, proptest, thiserror) is an example: in a project with other crates,
  apply the same rule with what the project uses, and never add a crate only because
  this file names it.
- **Apply what fits the size of the project.** A single-file program has no layers,
  and their absence is not a problem.
- **Architecture tests.** When the project encodes these conventions as tests (a
  module that parses the sources and fails on a broken rule), a failing one is the
  convention speaking: fix the code, never the test. When such a test keeps a
  baseline of old violations, never add to it; delete an entry only when the test
  says the unit no longer breaks the rule.

# Philosophy

We follow Domain Driven Design with a hexagonal architecture (ports and adapters),
with some opinionated decisions, and we give a lot of importance to tests. Code is as
functional as possible: a pure core (domain logic), effects pushed to the edges (HTTP,
the database, external processes).

# Layers

Three layers: application, domain and infrastructure.

## Application layer

The entry points: HTTP handlers most of the time, but also a CLI, event subscribers,
scheduled tasks. Its job is to **VALIDATE** the input and **TRANSFORM** it into value
objects, call the domain, and map the domain's result to a response DTO with the right
status code. For HTTP it parses the request, returns an HTTP error when it is invalid,
and never lets an unvalidated value reach the domain.

## Domain layer

The **BUSINESS LOGIC**: entities, value objects, domain services, domain events. It
implements the business rules and **ORCHESTRATES** calls to the ports. It does not
depend on HTTP, the database or any adapter technology; small concessions (`anyhow`
for the errors that come back from ports, `chrono` for time) are fine.

## Infrastructure layer

Implements the ports and **COMMUNICATES WITH EXTERNAL SYSTEMS**: repositories over the
database most of the time, but also clients of external APIs and wrappers of external
processes. As a convention, even if it belongs in the domain, a port's trait lives in
infrastructure, in the same file as its implementation, because that is convenient
when adding methods. `repositories/` holds one aggregate's dedicated port
implementation; `shared/` holds infrastructure usable across aggregates, port or not
(the clock, the event outbox, the connection).

No behaviour hides in this layer. Repositories are as simple as possible and behave
like collections (`find`, `find_by_id`, `list`, `insert`, `save`, `delete`). Business
rules, entity transformations and domain event publishing live in the domain; infra
only operates on entities, plus optional logging. Write operations take the entity,
not loose fields; `delete` may take the identifier. Reads return entities or
collections of entities.

# Code

## File structure

Domain code is organised in one module per aggregate:

```
src/
  main.rs                      # composition root (or one container module it calls)
  domain/
    <aggregate>/
      mod.rs                    # declares the submodules, re-exports their types
      <value_object>.rs         # one file per value object, named after the type
      <entity>.rs               # named after the type, even if it repeats the folder
      errors.rs                 # every error type of the aggregate, together
    services/                   # every aggregate's use-case services, together, flat
      <use_case>.rs              # one domain service per use case: widget_creator.rs
    shared/
      errors.rs                  # ValidationError, shared by every value object
      <shared_vo>.rs
  application/                  # every entry point (adapter), one folder per interface
    http/
      mod.rs                     # the services struct and the router wiring only
      error.rs                   # ApiError + From<ValidationError>
      blocking.rs                # run_blocking, when the services are synchronous
      validation.rs              # required() and the shared missing-field messages
      <resource>/
        mod.rs                    # handlers only; ends with `#[cfg(test)] mod tests;`
        dto.rs                    # request and response wire types + From<Domain>
        tests.rs                  # the handlers' acceptance tests
    cli/                         # only if the project has a CLI
      mod.rs                     # the clap definitions: the CLI's routing
      <command>.rs               # one file per command's orchestration
    subscribers/
      <subscriber>.rs            # one file per subscriber
    tasks/
      <task>/
        mod.rs                   # the task handler; ends with `#[cfg(test)] mod tests;`
        tests.rs                 # the task's acceptance tests
  infrastructure/
    repositories/
      <implementation>_<port>.rs # port trait + its implementation, together
    client/                      # port-shaped adapters nothing in domain/ injects
      <port>.rs
    shared/
      <thing>.rs
```

## Files and names

- Files are snake_case, named after the single type or concept they hold (`user.rs`
  holds `User`, `user_id.rs` holds `UserId`). Types are PascalCase, functions and
  modules snake_case.
- No generic file names: not `types.rs`, `utils.rs`, `helpers.rs`, `entity.rs`,
  `value_objects.rs`, `ports.rs`, `models.rs`. An aggregate's `errors.rs` is the one
  deliberate exception, and a `mod.rs` only declares and re-exports, except where the
  layout above gives it a role.
- Every value object gets its own file.
- A port is named after the concept it fronts, not the one method it exposes today
  (`WidgetRepository`, not `WidgetLookup`). "Repository" is used loosely for "adapter
  implementing a domain port", not strictly persistence.
- `infrastructure/repositories/` files are named `<implementation>_<port>.rs`
  (`sqlite_playlist_repository.rs` implements `PlaylistRepository` with SQLite,
  `youtube_video_downloader_repository.rs` implements `VideoDownloaderRepository`
  against yt-dlp): the prefix says which technology backs the port. Files in
  `shared/` and `client/` are named after the thing itself.
- **Fn ordering**: in every `impl` block, and among the free functions of a file:
  `new` first (if any), then every `pub` method or trait-impl method (a trait impl is
  the type's public surface even without `pub`), then private helpers. No exceptions,
  including a repository's `row_to_*` mapping helpers, which go after the trait
  methods they support.

## Value objects

- A value object is a newtype or a struct with a private field, built only through a
  constructor that validates: `pub fn new(value: impl Into<String>) -> Result<Self,
  ValidationError>`. Its validation rules live in that constructor, nowhere else.
- Every constructor fails with the one shared `ValidationError(String)`
  (`domain/shared/errors.rs`), never a per-value-object error type. The application
  layer maps it once (`impl From<ValidationError> for ApiError` → 400), so handlers
  build value objects with a plain `?`.
- Inside the domain the type is the proof of validity: services take value objects,
  not raw strings or numbers, and never validate again.

## Entities

State transitions live on the entity, never as behaviour-named repository methods and
never inlined in a domain service operating on anemic data. Transitions are
immutable: a method takes `self` by value and returns a new `Self` with struct-update
syntax (`Self { thumbnail, ..self }`), never `&mut self`. Name it `with_<field>` when
it only sets one field (`with_thumbnail`); a verb (`mark_downloaded`,
`start_download`) is for a transition with domain meaning beyond setting a field.

Read models (`*View`: `TaskView`, `ChannelView`) hold the flat fields they expose, not
the entity they are derived from.

## Errors

- **Domain errors are values**: every operation that can fail for a business reason
  returns `Result<T, SomeUseCaseError>`. The error is an enum per use case
  (`CreateChannelError`) in the aggregate's `errors.rs`, implementing `Display` and
  `std::error::Error` (by hand, or with `thiserror` when the project uses it).
- **Ports have no typed errors**: a port method returns `anyhow::Result<…>`. No
  `RepositoryError`, `LookupError` or other infrastructure error types. A domain
  service gives an infra failure meaning by wrapping it in a variant of its use-case
  error (`Repository(anyhow::Error)`, `Lookup(anyhow::Error)`).
- **Absence is `Option`**, not an error and not a sentinel.
- **Panics are for defects only.** Production code never calls `unwrap()`, `expect()`
  or indexes on something that can fail at runtime (input, I/O, a lookup). `expect`
  is for an invariant the code guarantees (a constant regex, a poisoned lock), with
  the invariant in its message. No `todo!()`, `unimplemented!()` or `dbg!` in
  committed code.
- **Exhaustive matches on our own enums**: no `_` arm, so a new variant is a compile
  error at every place that must decide what to do with it.

## Ports and repositories

- A port method either **reads** (returns `anyhow::Result<Entity>`,
  `anyhow::Result<Vec<Entity>>` or `anyhow::Result<Option<Entity>>`: an entity or a
  collection, never a wrapper or an outcome enum) or **writes** (returns
  `anyhow::Result<()>`). A repository returns the entities its name implies
  (`UserRepository` returns `User`).
- Ports are traits (`pub trait WidgetRepository: Send + Sync`), injected as
  `Arc<dyn WidgetRepository>`.
- Business-meaningful outcomes that look like they belong in the repository ("was it
  created, or did it exist?") are decided in the domain service: call `find`, branch
  on `Some`/`None`, then `insert` or `save`. This trades database atomicity for keeping
  business logic out of infrastructure: a known, accepted race window.
- **No transactions across writes.** A use case that writes more than once (an entity
  and its event in the outbox) makes its writes one after the other, each through its
  own port, after every business check. If a later write fails, the earlier ones
  stay: an accepted risk, not a defect. No transaction port, no unit of work, and no
  repository method that writes two things to make them atomic.

## Domain services

A domain service file is laid out in four blocks, top to bottom, so a reader meets the
contract before the implementation:

1. The struct holding its dependencies, followed by an inherent `impl` with **only**
   `new`.
2. The service's interface: `pub trait <Service>Api: Send + Sync` declaring every
   public operation. Doc comments describing the contract go here, on the trait
   method, not on the implementation.
3. `impl <Service>Api for <Service>` with the implementation.
4. A second inherent `impl <Service>` with every private helper, never `pub`.

Supporting types the service returns (an outcome enum) and constants go above the
struct.

```rust
pub struct WidgetCreator {
    repository: Arc<dyn WidgetRepository>,
    clock: Arc<dyn Clock>,
}

impl WidgetCreator {
    pub fn new(repository: Arc<dyn WidgetRepository>, clock: Arc<dyn Clock>) -> Self {
        Self { repository, clock }
    }
}

pub trait WidgetCreatorApi: Send + Sync {
    /// Creates the widget, failing if one with the same id exists.
    fn create(&self, id: WidgetId) -> Result<Widget, CreateWidgetError>;
}

impl WidgetCreatorApi for WidgetCreator {
    fn create(&self, id: WidgetId) -> Result<Widget, CreateWidgetError> {
        self.ensure_absent(&id)?;
        let widget = Widget::create(id, self.clock.now());
        self.repository.insert(&widget).map_err(CreateWidgetError::Repository)?;
        Ok(widget)
    }
}

impl WidgetCreator {
    fn ensure_absent(&self, id: &WidgetId) -> Result<(), CreateWidgetError> {
        // ...
    }
}
```

- Callers depend on the concrete service type (`State<WidgetCreator>`) and `use` its
  `…Api` trait to call it: the trait makes the contract readable, it is not there for
  dynamic dispatch or mocking.
- Guideline, not a hard rule: every public operation reads at a glance, about **10
  to 15 lines of body** after `rustfmt`, as a sequence of named steps, each a private
  helper named for *what* it does. Lookup-or-fail `match`es, multi-arm outcome
  handling, event building and repeated `map_err` chains are the usual candidates to
  extract. When two arms or two operations share logic, extract it once. A genuinely
  complex algorithm may stay whole when splitting it would scatter it across helpers
  that only make sense together.
- **Keep the core pure where it can be**: logic that needs no ports (a scheduler, a
  playlist generator) is plain functions over immutable data, not a service with
  dependencies. A service orchestrates ports and calls pure functions; the pure
  functions do the thinking.
- Domain services are call-agnostic: they know nothing about HTTP, CLI, subscribers or
  tasks. Adapting a trigger into a domain call is the application layer's job.

## HTTP handlers (axum)

- A handler extracts only the services it uses (`State<WidgetCreator>`), never the
  whole services struct, which derives `FromRef` so the framework resolves the
  sub-state.
- Handlers return typed results, never an opaque `Response`:
  `Result<(StatusCode, Json<T>), ApiError>` when the status varies,
  `Result<Json<T>, ApiError>` for a plain 200, `Result<StatusCode, ApiError>` for a
  response with no body.
- Every failure is an `ApiError` (a status and a message, rendered as
  `{"error": ...}`). Input is validated with `?` only: value objects through
  `From<ValidationError>`, missing fields through `required(request.field,
  MISSING_X)?`.
- Domain errors are mapped explicitly per variant, with no catch-all arm
  (`Err(e @ CreateChannelError::Lookup(_)) => Err(ApiError::new(StatusCode::BAD_GATEWAY, e))`).
  A mapping repeated across handlers gets one small function.
- **Blocking work never runs on the async runtime's threads.** When the services are
  synchronous (a SQLite connection, a blocking HTTP client), every service call from a
  handler goes through one helper (`run_blocking`, over `spawn_blocking`); do not
  judge per call whether it is needed. Never hold a `std::sync::Mutex` guard across an
  `.await`.
- Request and response DTOs live in the resource's `dto.rs`, with `serde` derives and
  `From<Domain>` conversions. A request DTO's fields are `Option<T>` of raw types
  (`Option<String>`, `Option<i64>`), so a missing field is an `ApiError` from
  `required()` and not the framework's own rejection. Response DTOs are flat and carry only the fields their
  consumers use: never wrap or `#[serde(flatten)]` another resource's response. A
  genuinely nested JSON object gets its own DTO.

## Style

- As functional as possible: iterator adaptors (`map`, `filter`, `filter_map`,
  `flat_map`, `fold`) over imperative loops; `Option` and `Result` combinators and `?`
  over nested `match`es; immutable bindings, `let mut` only where a mutation is the
  clearest form.
- Model alternatives with enums and let the compiler enforce exhaustiveness.
- Libraries over frameworks: no DI container; wiring is by hand in the composition
  root.
- No `#[allow(...)]` to silence a lint, no `unsafe` unless the design names why.

# Tests

Tests are classified by **where they enter the code**, not by what they fake. The goal
is to couple tests to behaviour, not to implementation, so code can be refactored
without breaking them.

- **Acceptance tests**: enter through an application adapter (HTTP handler, event
  subscriber, task, CLI command). The default and by far the most numerous kind.
- **Behaviour tests**: enter through a domain service or a pure domain function
  directly. The exception, reserved for domain logic too complex to cover through an
  adapter, plus **property-based tests** (proptest, where the project uses it) on the
  pure core, which are behaviour tests by nature.
- **Value object tests**: exhaustive validation rules, one file per value object.
- **Infrastructure tests**: a single adapter (repository, client) against its real
  dependency.
- **Contract tests**: an adapter against the real third party it talks to (an
  external API, a binary the program shells out to). Slow and needing credentials, so
  they are `#[ignore]`d and run by name by the project's script (see below).

Acceptance and behaviour tests follow the same persistence and test-double rules:
persistence is real, only external dependencies are faked.

## Test Plan groups

How a plan's `## Test Plan` groups map to these kinds:

| Test Plan group | Kind of test |
|---|---|
| 1. Through the entry point | Acceptance tests, per adapter (handler, subscriber, task, command) |
| 2. Real adapters | Infrastructure tests, per repository or client; a contract test when the adapter talks to a third party |
| 3. Below the entry point | Value object tests; behaviour or property-based tests only where this file allows them |
| 4. End to end | The happy path of each flow the change adds or changes, in the project's end-to-end suite (see below) |

## Where tests live and how they are named

- **In the same file**, in `#[cfg(test)] mod tests`, by default. HTTP handlers and
  tasks are the exception: their acceptance tests live in a sibling `tests.rs`
  (`<resource>/tests.rs`, `tasks/<task>/tests.rs`), declared with
  `#[cfg(test)] mod tests;` at the end of `mod.rs`, because they outweigh the
  production code many times over. A top-level `tests/` directory (which needs a
  `lib.rs`) only when a project independently justifies it.
- **Naming**: `it_should_<behaviour>[_if_<condition>]`, short enough to read at a
  glance. Drop `_if_…` when there is no precondition beyond valid input.
  - Name the behaviour, not the mechanics: no status codes, event or task type names,
    or lists of side effects. The asserts carry those details.
  - Happy path is the verb: `it_should_create_a_channel`.
  - Errors use *fail*: `it_should_fail_to_create_if_path_missing`.
  - Tolerated no-ops use *skip* or *ignore*: `it_should_skip_if_playlist_is_gone`.
  - When one module covers several operations, keep the operation in the name
    (`fail_to_delete_…` vs `fail_to_reconcile_…`).
- **Module layout**: imports, then every `it_should_*` test, then the helpers.
- **Data from a valid default**: requests, entities and expected values are built from
  a helper with a complete, valid default, overridden with struct-update syntax
  (`CreateChannelRequest { quality: None, ..create_request("@x") }`).
- **Whole-value asserts**: one `assert_eq!` against a complete expected value
  (`Ok((StatusCode::CREATED, some_channel_response()))`,
  `Err(ApiError::bad_request("<exact message>"))`,
  `repository.list().unwrap() == vec![..]`). Never field by field, never `len()`
  alone, never raw JSON (that only re-tests serde). Entities, value objects, DTOs
  and `ApiError` derive `Debug` and `PartialEq` for this. A use-case error that
  carries an `anyhow::Error` cannot: assert it with `matches!` on the variant.
- **Deterministic**: a fake clock for time, no real network, no sleeps. Wait for an
  outcome, never for a duration.
- In tests, `unwrap()` and `expect()` are fine: a panic is a failure with a trace.

## Acceptance tests

They test the domain logic and the application-level mapping: "I send this request and
I expect this response and these collateral effects". For subscribers, publish events
and assert the final state of the repositories; tasks likewise.

HTTP acceptance tests call the handler function directly with only the service it
uses, not through a `Router`. A small helper per handler unwraps the `Json`
(`create(service, request) -> Result<(StatusCode, ChannelResponse), ApiError>`). Route
wiring (paths, methods, which handler a route reaches) is covered by the end-to-end
suite: every route a client calls is exercised there. A project with no end-to-end
suite tests each route once through the router instead (`tower::ServiceExt::oneshot`),
for its wiring only.

Every test has the same 7 steps, top to bottom and inline: test database +
repositories and fakes → seed them → build the service with `Service::new(..)` → build
the request → call the handler → assert the response → assert the side effects
(repositories, outbox events, scheduled tasks, fake state).

- No fixture structs that bundle fakes and repositories, and no `service()` →
  `service_with()` builder chains: they hide which dependencies a test uses and make it
  easy to skip asserting them. The one allowed exception is a constructor helper for a
  service with many ports no test observes: it takes the asserted repositories as
  parameters and fills in the rest. A test that observes one of the ports the helper
  fills in builds the service inline instead of growing the helper or adding a second
  one.
- Seed state directly into repositories, never by calling another handler: a test
  only exercises the handler it names.
- DTO mapping is covered through handler responses, not with standalone DTO tests.

A domain service reached from several adapters (a reconciler called from a task, a
subscriber and a handler) has its logic tested exhaustively through one primary
adapter, the one that does the recurring work. Every other adapter tests only what
differs for it plus one happy path proving the service is wired. When an adapter's
call path starts to diverge inside the service, the tests for that difference go in
that adapter.

Tests whose request is rejected before reaching the service (a validation 4XX) assert
the response only and need no seeded database: their helper builds the repositories on
an **unmigrated** in-memory connection, so a request that wrongly got through fails
loudly instead of passing.

## Behaviour tests

Ideally domain services are not tested directly: acceptance tests cover them. A
behaviour test is justified only for domain logic too complex to reach from an adapter;
it calls the service directly and asserts its result plus the final state of the
repositories, under the same persistence and fake rules. Before adding one, check that
the acceptance tests of the adapters calling that service do not already cover it.

Pure domain functions may get property-based tests asserting invariants ("the schedule
has no gaps or overlaps"), alongside a few example-based tests for readability. They
call the function directly: no database, no fakes.

## Persistence and test doubles

**Persistence is real, not faked.** When the database is an embedded engine (SQLite),
which is fast, cheap to create and *is* the production engine, acceptance and
behaviour tests wire the real repositories against a fresh database per test. This
catches SQL, row-mapping, ordering, upsert and constraint bugs that a hand-written fake
silently re-implements and drifts from. With a networked database, the same rule holds
through a container (testcontainers) when the project has one; otherwise follow what
the repository does.

- Every test starts with a fresh database (`let db = TestDatabase::new();`): freshly
  migrated, in its own temporary directory, removed when the test ends, so tests run
  in parallel without sharing state. No pool of pre-migrated databases.
- The test database is opened by the same connection code as production (pragmas,
  WAL, busy timeout), so tests exercise the real setup.
- Seed and assert through the port traits (`insert`, `list`, `find`), never through raw
  SQL in a test. When a whole-table assertion needs a read the port does not have, add
  a `#[cfg(test)]` inherent method on the implementation rather than widening the port.
- Storage-assigned values (autoincrement ids) are deterministic in a fresh database:
  assert them as real values.
- Domain events are asserted through the real outbox, read back through its own
  repository and compared with whole expected rows. Scheduled tasks likewise.

**Fakes are for everything else**: out-of-process or side-effecting dependencies
(external APIs, processes the program runs, outbound HTTP, filesystem-backed ports).
Fakes are hand-written and as simple as possible, **no mocking library** (no
`mockall`): state-based (backed by a `Mutex<Vec<T>>`), with constructors for failure
scenarios (`failing()`, `unavailable()`). A fake lives in the file of the port it
implements, under `#[cfg(test)]`.

The clock is a port and is faked (`FixedClock`), so time is deterministic and stored
timestamps are assertable. Generated ids that a test must assert come from a port too
(sequential in tests).

## Value object tests

Each value object's rules are tested exhaustively in its own file: every accepted and
rejected input, asserting the exact `Ok(vo)` or `Err(ValidationError(message))`.
Acceptance tests do not repeat those rules: per endpoint, one invalid-value test proves
the `ValidationError` → 4XX mapping, plus tests for the adapter's own checks (a
required field missing). Services take value objects, so the type system already
guarantees an adapter validates before calling the domain.

## Infrastructure and contract tests

Infrastructure tests use the real dependency, colocated with the adapter:

- Embedded engine (SQLite) → a real instance. Acceptance tests already exercise these
  repositories end to end, so their own tests focus on what those do not reach:
  row-mapping edge cases, ordering, conflict handling.
- Networked service (Postgres, Kafka, Redis) → testcontainers.
- Outbound HTTP dependency → the real client against a local fake server (mockito),
  not a container.
- Process wrappers → the real binary against a tiny fixture, when feasible.

A test against the real third party (its live API, its real binary with network) is a
contract test: it lives in a dedicated module next to the adapter (`mod
youtube_contract_tests`), is `#[ignore]`d so `cargo test` skips it, and the project's
script runs those modules by name. Any other `#[ignore]` is a test that never runs.

## End-to-end tests

The project's end-to-end suite (a Playwright suite against the built program, or tests
that start the real binary) is the only layer that proves everything works together,
so every user flow has its happy path there. It is slow, so that is all it holds: the
test pyramid stands, and edge cases, errors and validation are tested in the fast
suite. It follows the suite's own layout and helpers, not the rules above.

# Deliberate deviations. Don't "fix" these

Some of these deviate from DDD and hexagonal orthodoxy on purpose, for convenience or
to avoid overengineering:

- Port traits live in `infrastructure/`, not `domain/` (dependency direction
  inverted, traded for editing convenience).
- Ports have no typed error enums: everything is `anyhow::Error` until the domain
  service gives it meaning.
- An idempotent "create" use case is two non-atomic port calls (`find` then
  `insert`), not one atomic upsert.
- A number allocated from what is already taken (the next index of the day: the max of
  the same group, plus one) is one atomic repository write that returns the allocated
  value, not `find` + compute + `update`: concurrent tasks would otherwise read the
  same max and store a permanent duplicate. The value rules (first of the day, `+1`)
  still live in the domain; the repository only does the atomic "max then write".
- A use case that writes more than once does it in separate port calls with no
  transaction around them: a failure in between leaves the first writes done.
- Orchestration lives in `domain/services/`, not in a separate application-services
  layer. `application/` holds only adapters that translate an external trigger into a
  domain call.
- Callers depend on a service's concrete type, not on `dyn …Api`: the trait documents
  the contract, it is not a seam for mocking.

If code looks like it violates textbook architecture in one of these ways, it is
intentional. Never change it on your own: it is not a finding and not something to fix
automatically.
