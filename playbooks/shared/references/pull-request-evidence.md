# Evidence in a pull request

How the Evidence section of a pull request is produced and laid out. The evidence
proves the change that the "What" section describes: a reviewer must see that change
without running the code.

## What to capture

- Capture the main change, not a side effect of it. If a fix restores a command that
  failed, a screenshot of a new loading style does not prove the fix: the command and
  its result do.
- For a fix, the "before" with the failure is the most important part. Never skip it
  because the page looks the same: capture the failure in the form that shows it (a
  console error, a response, a command's output).
- Pick the formats for the kind of change. A pull request can need more than one:
  - **Behaviour without a visual change** (commands, API endpoints, scripts): the
    same input on each side and the output of each side (command and output, request
    and response) in code blocks. Trim long outputs to the relevant fields.
  - **Visual change** (pages, emails, copy): screenshots.
  - **Flow** (several steps or an interaction): a short video or GIF.
  - **Architecture change** (a decision or routing flow that changes): before and
    after diagrams. Add them to the other evidence; they do not replace it.
- No evidence section only when nobody can observe the change outside the tests and
  the architecture does not change (config, CI, docs, tests, a refactor inside one
  component).

Everything is produced for real, on the pushed commit: command output is run, never
written from memory and never taken from a file an earlier phase left.

## Structure of the section

1. Start with one line that tells where each side comes from: the base commit, the
   branch, the environment, the URL or state, and the shared input. For example:
   "Before is `main` at `a3d91f2` and after is this branch, both on the local dev
   server at `/pricing` with the same seed data."
2. Put the main change first. Then the scenarios and the variants.
3. One block for each thing to prove: a `###` heading and one sentence that tells the
   reviewer what to look at. Then the evidence.
4. Pick the layout of each block:

| Layout | Use it for |
|---|---|
| Before/after table | The main change. |
| Close-up crop | A defect of a few pixels. The same crop and zoom on both sides. |
| State grid | One column for each state the reviewer cannot infer from the main case (empty, error, long). |
| Variant matrix | One row for each variant (width, theme, language) and one column for each side. |
| One subsection per platform | The same check on several platforms, browsers or environments. |
| Inline GIF and linked video | A short flow as a GIF, and the full walkthrough as a video. |
| Pair of diagrams | An architecture change, with Before above After. |

## Producing it

1. Create a temporary directory outside the repository
   (`mkdir -p "$TMPDIR/pr-evidence"`). Never commit screenshots or videos.
2. Capture the "before" state from the base branch and the "after" state from the
   task's branch, with the same input. For the "before", use a second worktree of the
   base branch in a temporary directory and remove it afterwards; never switch the
   task's worktree to another branch.
3. Sources for each kind of change:
   - **Commands and endpoints**: run them against the real program of each side.
   - **Web pages**: a browser automation tool against the local dev server of each
     side.
   - **Emails**: render the template with the same sample parameters on each side,
     write the result to an HTML file and take a screenshot of it.
   - **Architecture**: read the code of each side
     (`git show origin/<base>:<path>` for the "before") and draw the components the
     diff touches.

If a format needs a tool you do not have (a browser, a screen recorder), the evidence
cannot be produced: that is a question for a human, never a reason to replace it with
something weaker without saying so.

## Screenshots

- For a visual change on the web, capture desktop (1440 px) and mobile (390 px), on
  both sides, in a variant matrix.
- If the change exists at one width only (a menu that shows only on mobile), capture
  that width and write why the other one is missing.
- Add other variants (dark mode, tablet, languages) only if the change affects them.
- Use the same viewport and the same crop on both sides of each width.

## Videos

- Show all the relevant part of the screen: the place of the action and its result.
  If the result shows far from the click (a toast, a side panel), keep both in the
  frame.
- Show where each click happens: a visible cursor and a mark on each click.
- Type at a readable speed, and show keyboard shortcuts on the screen.
- Wait about one second after each action, so the reviewer sees the result before the
  next step.
- Keep each video under 60 seconds and under 10 MB. Split a longer flow.
- Write one sentence above each video with the steps it shows and its duration: a
  video has no alt text.
- If the flow changes, record each side with the same steps.

## Architecture diagrams

- One kind only: a `flowchart TD` with decision nodes, for a decision or routing
  flow that changes. The order of calls and the dependencies between modules are
  not drawn: the plan does not draw them either.
- Draw a Before diagram and an After diagram with the same node names, one above the
  other. Mermaid does not render inside a table.
- Mark what is added in green, what is removed in red with a dashed line (in Before
  only) and what changes in amber, and write the legend line above the pair:

  ```
  classDef added fill:#d4f5d4,stroke:#2e7d32,color:#000
  classDef changed fill:#fff1c2,stroke:#b58900,color:#000
  classDef removed fill:#f8d4d4,stroke:#c62828,stroke-dasharray:4,color:#000
  ```

  Never leave out `color:#000`: without it a dark theme draws white text on the
  light fills. Set no other colour and no theme.
- For a new flow with no "before", draw only After, with all of it marked as added.
- Draw only the affected part, with about 12 nodes at most. One pair for each
  affected flow.
- Diagrams are Markdown: they go in the body and need no upload.

## Attaching images and videos

Use the `--attach` flag of `gh pr create` or `gh pr edit`. It needs gh 2.99.0 or
later (`gh --version`) and works on GitHub.com only.

- Reference each file in the body by its absolute local path, and pass the same path
  to `--attach`: gh uploads it and rewrites the reference with the URL. Run `gh` from
  the repository root.
- A file that the body does not reference is appended at the end of the body. gh
  always appends a video: move it under its sentence with a second `gh pr edit`.
- Repeat the flag for each file, up to 50 per command.
- If some uploads fail, gh still creates the pull request and exits with a non-zero
  status: run `gh pr edit --body-file … --attach …` again with the missing files.
- Afterwards, make sure no local path stays in the body and each diagram renders.

```markdown
|             | Before                                                         | After                                                        |
| ----------- | -------------------------------------------------------------- | ------------------------------------------------------------ |
| **Desktop** | ![Card before, desktop](/tmp/x/pr-evidence/before-desktop.png) | ![Card after, desktop](/tmp/x/pr-evidence/after-desktop.png) |
```

```bash
gh pr create --base main --title "fix(courses): align course card price" \
  --body-file "$TMPDIR/pr-body.md" \
  --attach "$TMPDIR/pr-evidence/before-desktop.png" \
  --attach "$TMPDIR/pr-evidence/after-desktop.png"
```

With an older gh, command output goes in the body as text; images or videos that
cannot be attached are a question for a human.
