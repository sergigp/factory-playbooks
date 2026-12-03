# TypeScript frontend conventions

The rules for browser apps, on top of `typescript.md`, which holds what is common
(file naming, Zod at every boundary, style, test naming). Read that first.

The examples name React, React Router, TanStack Query, Testing Library with
user-event, and jsdom. They are examples: apply the same rule with what the project
uses.

# Philosophy

A component renders state and turns user actions into calls; it does not hold the
logic. What can be decided without React (formatting, deriving what to show,
validating a form, ordering a list) is a pure function in `lib/`, tested on its own.
Server data has one owner, the query cache. Tests drive the app the way a person
does, and fake only the network.

# File structure

```
src/
  main.tsx                  # composition root: providers, router, query client
  routes.ts                 # the route table and the functions that build URLs
  api/
    http.ts                 # the one fetch wrapper: base URL, JSON, error bodies
    <resource>.ts           # one function per endpoint, each parsing its response
  queries/
    <resource>.ts           # query keys, query hooks and mutation hooks for a resource
  screens/
    <screen-name>.tsx       # one per route: reads params, composes components
  components/
    ui/                     # design-system primitives: no app logic, no data access
      <primitive>.tsx
    <component-name>.tsx    # app components shared by several screens
    <feature>/              # a feature's components, when several belong together
      <component-name>.tsx
  hooks/
    use-<thing>.ts          # React state or effect logic shared by components
  lib/
    <concept>.ts            # pure functions: no React, no fetch, no browser APIs
  test-support/
    render.tsx              # renderWithProviders
    api.ts                  # the fake network
    builders.ts             # aVideo(), aChannel()… one per response type
    setup.ts                # stubs for what jsdom lacks, loaded once
```

- **One exported component per file**, named after it (`video-grid.tsx` exports
  `VideoGrid`). Small private components it alone uses may live in the same file,
  after the exported one.
- **URLs are built in `routes.ts` only.** A component never writes a path by hand;
  a route's params are read and parsed in its screen.

# Talking to the server

- **`api/` is the only code that calls `fetch`.** Each endpoint function parses the
  response with a Zod schema and returns the inferred type. A failure body
  (`{"error": string}`) becomes a thrown `Error` with that message, in `http.ts`.
- **A typed client is only the transport.** When the backend exports types for a
  client (Hono's `hono/client` over `AppType`), the endpoint functions of `api/` use
  it to make the call, and still parse the response with its schema: the client's
  types are a claim, not a check. Components and hooks never call the client.
- **Where the schemas come from**: with a TypeScript backend in the same workspace,
  import the request and response schemas from the shared domain package (see
  `backend.md`); never redefine them. Otherwise the schema of each response lives in
  its `api/<resource>.ts`, written from the backend's contract.
- **Server state lives in the query cache only.** Components read it through query
  hooks from `queries/`, never by calling `api/` directly and never by copying it into
  `useState` or a global store. A mutation hook invalidates (or updates) exactly the
  query keys whose data it changes; the keys are built by functions in the same file.
- **Polling, retries and stale times** are set per query in `queries/`, not in
  components.

# State

Each piece of state has one home:

| State | Home |
|---|---|
| Data from the server | The query cache, through `queries/` hooks |
| What the URL should share or restore (filters, selected tab, search) | The URL, through the router |
| Choices remembered across visits | Browser storage, through a hook that parses with Zod |
| Everything else (open dialogs, field values while editing) | Local component state |

A global store is added only when none of these fits, and the plan says why.

# Components

- **Props in, events out.** A component receives values and callbacks
  (`onSave`, `onOpenChange`); a screen or a hook decides what they do.
- **Logic out of JSX.** A conditional with more than one branch, a derivation or a
  format moves to a function in `lib/` with a name that says what it decides
  (`channelNoticeLead`, `formatDuration`), and gets its own tests.
- **Hooks** hold React-bound logic shared by components (a remembered choice, a
  debounced value, a media query). A hook that only wraps one query belongs in
  `queries/`.
- **Forms** validate with a Zod schema: the backend's request schema when it is
  shared, a form schema in `lib/` otherwise. The error shown is the schema's message.
- **Accessible by construction**: every control has an accessible name (a label, a
  visible text, or `aria-label`), dialogs have titles, and interactive elements are
  buttons, links or inputs, not clickable `div`s. The tests depend on it.
- **Styling** uses the project's primitives in `components/ui/` and its design
  tokens; no one-off colours or sizes in an app component.

# Testing

The kinds of test, by where they enter:

- **Component tests**: render a screen or a component inside the real providers and
  drive it as a person does. The default, and by far the most numerous kind.
- **Logic tests**: a `lib/` function, called directly. Exhaustive over its cases,
  like a value object test on the backend.
- **Hook tests** (`renderHook`): only for a hook whose logic a component test cannot
  reach in reasonable steps (timing, storage edge cases).

## Test Plan groups

How a plan's `## Test Plan` groups map to these kinds:

| Test Plan group | Kind of test |
|---|---|
| 1. Through the entry point | Component tests, per screen (or per shared component with behaviour of its own) |
| 2. Real adapters | None in the unit suite. What only a real browser shows is an end-to-end test (group 4) when it is a flow's happy path, otherwise a check of the plan's `## Verification`, driven in a headless browser; only what no tool can reach (visual judgement, a real device) is a manual check for the reviewer |
| 3. Below the entry point | Logic tests of `lib/` functions and schemas; hook tests only where this file allows them |
| 4. End to end | The happy path of each flow the change adds or changes, in the project's end-to-end suite (see `typescript.md`) |

## Component tests

Every test reads top to bottom, inline: declare the network → render → act → assert
what the person sees → assert the requests a write sent.

- **Real providers, fresh each test**: one `renderWithProviders(ui, { route })` helper
  builds a new query client (retries and polling off) and a memory router at the
  given route. No other wrapper helpers.
- **Only the network is faked**, at `fetch`, through one helper that takes a route
  table (`'GET /api/channels': [aChannel()]`, an error as `{ status, error }`). An
  unrouted request fails the test, so a test exercises only the endpoints it
  declares. Never mock `api/`, `queries/`, hooks or components.
- **Act like a person**: `userEvent` for typing and clicking; find elements by role
  and accessible name, label or visible text. A `data-testid` only where nothing a
  person perceives identifies the element; never class names or DOM structure.
- **Assert what the person sees**: the text, the state of a control (checked,
  disabled), what appears or disappears. Wait with `findBy…`/`waitFor` for an
  outcome, never with timers.
- **Assert writes by their request**: for an action that sends data, assert the
  method, the path and the whole body sent, plus what the screen shows after.
- **Validation is not repeated**: a schema's or a `lib/` function's rules are tested
  in its own logic tests. A form gets one invalid-input test proving the error is
  shown and nothing is sent.
- **Loading and failure** states are tested through the network helper (a response
  held pending, an error response), not by mocking a hook's return value.
- A component used by several screens has its behaviour tested once, through the
  screen that relies on it most, or in its own component test; other screens test
  only what differs for them.

## Doubles and environment

- What jsdom lacks (`matchMedia`, `ResizeObserver`, media playback, scrolling,
  storage quirks) is stubbed once in `test-support/setup.ts`, never per test. A test
  that needs a different viewport switches it through a helper of that file.
- Browser storage is real (jsdom's or an in-memory one from the setup) and cleared
  after each test.
- Time is faked with the test runner's fake timers only in a test that depends on it.

# Deliberate deviations. Don't "fix" these

- Response schemas defined in the frontend when the backend is not TypeScript: they
  duplicate the backend's contract by necessity.
- Visual layout, animation and real-device behaviour have no unit tests: what a
  headless browser can show is checked there, and only what needs a person's eye or
  a real device is the reviewer's.

If code looks like it violates these rules in one of these ways, it is intentional.
Never change it on your own: it is not a finding and not something to fix
automatically.
