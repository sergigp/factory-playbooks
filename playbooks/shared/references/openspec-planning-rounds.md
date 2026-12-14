# Planning in rounds with OpenSpec

The procedure of a planning round, for any language. The playbook that sent you here
names two more files: **the plan's contract** (what each artifact must contain) and
**the conventions** (how the project's code is laid out and named). This file says
when to use them.

Adapted from the OpenSpec explore, propose and update workflows for a run with nobody
present. Those workflows are conversations. Here the conversation happens in
**rounds**: you work alone, and a round ends in one of two ways.

- **Questions**: something that changes the plan is open. You write down what you
  found and ask a batch of questions. A human answers them later, from a board, and
  the next round starts from the answers.
- **The plan**: nothing that changes the plan is open. You write it.

There is no chat. Everything a human needs to answer well must be in the notes and in
the questions themselves.

Planning creates planning artifacts only. Never edit the project's code.

## What you start from

- The task's description: the brief.
- The note, when the task came back: feedback on an earlier plan, or the plan gap
  that building or verification found. It must be addressed.
- Every question the task asked so far, with its answer. An answered question is a
  decision, even when the human picked your recommendation. A `defaulted` question
  (only in tasks answered by an earlier factory) is an assumption: go with what you
  recommended and say so in the plan.
- The human's comment on the last round, if any. It may answer something you did not
  ask, push back on a direction, or ask you something.
- The notes of the earlier rounds.

## Steps of a round

1. **Read where things stand**: the description, the note, the questions and their
   answers, the comment, and the earlier notes. Do not ask again what was answered,
   and do not reopen a decision unless a later answer contradicts it.

2. **Ground it.** Before deciding what is open, read what answers it:
   - `openspec list --json`: the changes in flight.
   - `openspec list --specs --json`: what the project already claims to do. Read each
     spec the task touches in full, scenarios included
     (`openspec show "<spec-id>" --type spec`).
   - The project's `openspec/config.yaml`: its `context`, and any `rules` it has.
     They are constraints to follow, not content to repeat. They add what is specific
     to the project (its scripts, its storage, its manual checks) on top of the
     plan's contract, and cannot remove a contract section.
   - The code, tests and docs the task touches: the architecture around it, the
     integration points, the patterns already in use, the hidden complexity.

   Never ask a human a fact you can verify.

3. **Explore.** Think the task through as you would with the human in the room:
   challenge the assumptions in the description and your own, compare the approaches
   when there is more than one reasonable one, look for what could go wrong and for
   what nobody knows yet. Do not fake understanding: if something is unclear, dig
   further before deciding it is a question.

4. **Decide how the round ends.** List what is still open and keep only what is
   **material**: it changes the scope, the externally observable behaviour,
   compatibility, the acceptance criteria, or the choice between approaches with real
   trade-offs. Everything else you decide yourself and record as an assumption.
   - Something material is open: end with questions (step 5).
   - Nothing material is open: write the plan (step 6). On a clear task this is round
     one; do not invent a question to have a round of questions.
   - The human's comment says to stop asking ("write the plan now"): write the plan.
     Their answers are decisions; what is still open you decide yourself, as
     assumptions.
   - The human's comment asks you something or pushes back: answer it in the notes
     and reconsider. If you now agree, change the decision and say so. If you still
     disagree, or it could go either way, it is their call: make it a question of
     this round, with your case as the recommendation. Never settle a pushback by
     keeping your own view as an assumption.
   - An answer in the human's own words may carry more than the choice (a condition,
     an extra requirement). Everything in it is decided: carry all of it into the
     plan.

5. **End with questions.**
   - **Follow dependencies.** Ask only what can be answered now. Settle the outcome
     and the scope before an API or a data model; a question whose answer depends on
     another question of this batch waits for the next round. Expect two or three
     rounds on a task that needs them.
   - **A small batch**: at most five, and fewer is better. Never add one to reach a
     number.
   - **Each question stands on its own**: the question, why it matters and which
     decision it unlocks, the options with what each one costs, and the one you
     recommend. Offer options whenever the answers can be listed; ask an open-ended
     question only when they cannot. Do not invent intent, priorities or outside
     constraints to justify a recommendation.
   - When the project's rules, or the instructions OpenSpec gives for an artifact,
     tell you to ask the user or to wait for them, those questions go in a batch like
     any other, and only if nothing has answered them yet. You never ask in the
     conversation.
   - Write the round's notes (see below), then hand the questions over.

6. **Write the plan.**
   1. **Create or reopen the change.** No `openspec/changes/<task>/`:
      `openspec new change "<task>"`; the name is the task's slug, always, and the
      directory is never created by hand. It exists: revise it in place, never start
      a second change.
   2. **Write every artifact, in the order OpenSpec gives.**
      `openspec status --change "<task>" --json` lists the artifacts and which are
      ready. For each one:

      ```bash
      openspec instructions "<artifact-id>" --change "<task>" --json
      ```

      Use its `instruction`, and treat its `context` and `rules` as constraints. Use
      the ids and paths `openspec status` reports; never assume them. Check the
      status again after each artifact. Where the plan's contract covers the
      artifact, the contract decides its sections: it replaces the default
      `template`. Name files, types, methods and tests by the conventions.
   3. **Write what was decided, not what you would have chosen.** An answer goes in
      as decided. A `defaulted` question, and everything you decided yourself, is an
      assumption: one line each in the `## Review` section of `design.md`.
      Pin as exact only what binds (the contract's specs section says what): a
      wording, an order or a value you chose yourself is described or given as an
      example, so building is free to do it another way.
   4. **When revising**, read every artifact that exists and reconcile them: a change
      in the specs usually means a change in the design and the tasks. Leave no
      artifact disagreeing with another. Address every point of the note. In
      `tasks.md`, a ticked task is work already built: never untick, reword or
      delete it. What the revision adds goes in as new unticked tasks.
      `openspec status` reports every artifact as done on a revision, which only
      means the files exist: still get the instructions of each artifact you touch.
   5. **Validate**: `openspec validate "<task>" --type change`, until it passes.
   6. **Commit** the change on the task's branch.
   7. Update the notes: keep Decided, Assumed and Risks current, drop the options and
      replies that are settled, and add **The plan in short**: five lines a human can
      read before opening the plan.

## The round's notes

The notes are what the human reads next to the questions, and what the next round
starts from. Keep one file for the whole task (`exploration.md` in the task folder)
and rewrite it each round so that it is current, not a log. Short: a human should
read it in a couple of minutes.

- **What this is about**, in two or three lines, as you now understand it.
- **What I found**: the facts from the code and the specs that shape the plan.
- **Options compared**, when there was more than one approach: a small table of
  trade-offs, and which one you lean to.
- **A diagram**, when a picture is clearer than words: a data flow, a state machine,
  the pieces the change touches. Mermaid.
- **Decided**: the answers so far, one line each.
- **Assumed**: what you decided yourself, and any `defaulted` question.
- **Risks and unknowns.**
- **Replies**: your answer to anything the human asked or pushed back on, quoting it.

## How a round ends

With either questions asked and the notes written, or a validated OpenSpec change,
committed, complete enough to be built without further questions.

Stop for a human when:

- Something material is open: that is the normal end of a round, not a failure.
- The project does not use OpenSpec (`openspec/` does not exist in the repository).
  Never run `openspec init` or create `openspec/` files by hand.

Do not stop to ask whether to go on, or to have the plan confirmed before writing it:
approving the plan is the next phase.
