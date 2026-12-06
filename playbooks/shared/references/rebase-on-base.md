# Rebase on the base branch

How a playbook brings the task's branch up to date with the base branch. It never
pushes: the playbook that follows it does.

1. **Nothing may be uncommitted.**
2. `git fetch origin`. If `origin/<base-branch>` is already an ancestor of `HEAD`,
   there is nothing to do: stop here.
3. `git rebase origin/<base-branch>`.
4. **Resolve the conflicts.** For each conflicted file, find out what each side meant:
   the task's side from its plan and its commit, the base branch's side from
   `git log -p <merge-base>..origin/<base-branch> -- <file>`. Keep both: the base
   branch's change stays, and the task's change is applied on top of it.
   - If the task moved or renamed code that the base branch also changed, carry the
     base branch's change to the new place.
   - Conflicts in `openspec/specs/` (the task's change is already archived): keep the
     requirements of both sides.
   - `git rebase --continue` after each commit. Never `git rebase --skip`, and never
     take one side whole (`--ours`, `--theirs`) unless it already contains the other
     side's change.
5. **When both sides cannot be kept, decide which behaviour is right.** The specs,
   the task's plan and the base branch's commits and their messages usually say it:
   the base branch replaced on purpose something the task only touched in passing
   (keep the base branch's behaviour and adapt the task's code to it), or the task
   exists to change exactly that behaviour (keep the task's). Resolve it and go on.

   **Ask a human only when you cannot tell which behaviour is the right one.**
   `git rebase --abort` first, so the branch is left as it was. Write the question
   in terms of behaviour, not of code: what the program does on each side, as
   someone using it would see it, what each choice gains and loses, and the one you
   recommend. No file, function or line: a human must be able to answer without
   opening the diff.
6. **Run the checks again**: the build, test and lint commands
   (`factory config --json` shows them).
   - Fix a red result only when the integration with the base branch caused it (a
     renamed symbol, a changed signature, a moved file) and the fix does not change
     behaviour. Commit it on its own as `fix: adapt to <base-branch>`.
   - Anything else is a question for a human, asked the same way: what behaviour
     broke, not which test or line.

If conflicts were resolved by hand (steps 4 or 5 changed code, not only specs), say
so in the phase's summary, with each behaviour you chose in step 5 and why: the
factory and the reviewer must know that the merged result is new code.
