# A revise round

What every `revise` playbook does, whatever the language. The language playbook adds
the toolchain, the conventions and the checks.

## What the round receives

`factory instructions <task>` gives the round's **reasons**, one or more of:

- `rebase`: the base branch moved, and the pull request is behind or has conflicts.
- `ci`: CI went red on the pull request's last commit.
- `comments`: review comments to answer. Each one has an id, its author, whether the
  author is a person or a bot, the file and line, and the text.

Also read the pull request (`gh pr view <task> --json body,reviews,comments`) and the
archived change, `openspec/changes/archive/*-<task>/`, when the plan is OpenSpec: it
is the contract of what was built.

## Steps, in this order

1. **`rebase`.** Follow `rebase-on-base.md` steps 1 to 6; the push is step 5
   here. Do this first: the other reasons are
   answered on top of the up-to-date branch.

2. **`ci`.** Read the failed jobs (`gh pr checks <task>`, then
   `gh run view <run-id> --log-failed`). Reproduce the failure locally with the same
   command before you fix it. Fix the cause in the code, never in the CI
   configuration or by skipping a test. A test that fails only on CI and passes when
   it runs again is a flaky test: record it as a finding, do not fix it here. A
   failure you cannot reproduce or whose cause is outside the change is a question
   for a human.

3. **`comments`.** Sort each comment into one outcome, then act:

   | The comment is… | Outcome | What you do |
   |---|---|---|
   | An explicit request from a person, also one that changes a spec | `done` | Make the change. |
   | A question, a disagreement, or a request you can read two ways | `question` | `factory question add`, with the readings and your recommendation. Change nothing for it. |
   | New scope: something the plan never covered ("we should also…") | `follow-up` | Change nothing. The factory creates a backlog task from it. |
   | From a bot or an AI reviewer, and it would change behaviour or a spec | `finding` | `factory finding add`. Change nothing for it. |
   | From a bot, about style or a mechanical defect that changes no behaviour | `done` | Make the change. |

   - A person's request is the human's decision: it can change specs. A bot's comment
     never can.
   - **A behaviour change is built like in building**: a failing test first, then the
     code. Follow the conventions of the language playbook.
   - **A spec change** goes in `openspec/specs/` and in the archived change's
     `specs/` and `design.md`, in the same commit as the code, so the archive still
     describes what was built. Never un-archive the change.
   - One commit per comment, or per group of comments about the same thing, with a
     Conventional Commits message.

4. **Run the checks** the factory's gate runs (`factory gate <task>`), plus what CI runs
   and the gate does not. Fix what fails, in the code.

5. **Push.** `git push --force-with-lease` after a rebase, otherwise `git push`.

6. **Update the pull request's body**, as `../publish.md` step 5 says: it describes the
   current state of the whole pull request, never what changed in this round. Update
   **What changes**, **How I verified it**, **Complexity**, **Deploy steps** and
   **Rollback** when they changed. Keep what someone else wrote and the boxes someone
   already checked.

7. **Answer each comment on GitHub**, in its thread: one or two sentences with what you
   did and the commit, or why you did not change anything (the question, the
   follow-up, the finding). Resolve the thread only for `done` comments from bots;
   a person resolves their own threads.

8. **Record the outcome of each comment**:

   ```bash
   factory comment <task> <comment-id> <done|question|follow-up|finding> \
     --note "<one line>" [--finding <finding-id>] [--question <question-id>]
   ```

   For `follow-up`, the note is the backlog task's title and one sentence of
   description.

9. **Report**, with the risk of the pull request as it is now, the same flags as
   `../publish.md` step 8:

   ```bash
   factory report <task> done --complexity <low|medium|high> \
     --complexity-reason "<what makes it so>" [--deploy-steps] [--manual-rollback]
   ```

   Report `needs-human` instead when a `question` is open. Never lower the complexity
   to let the pull request merge alone. If step 1 resolved conflicts by hand, say so
   in the reason.

## Never

- Never merge the pull request, approve it, or dismiss a review.
- Never send the task back to planning, building or verification. Scope that the plan
  does not cover is a `follow-up`.
- Never edit CI configuration, branch protection or the checks to make them pass.
