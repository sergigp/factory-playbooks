# Rebase on the base branch

How a playbook brings the task's branch up to date with the base branch. Building,
publishing and revise follow it.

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
5. **When both sides cannot be kept, stop and ask a human.** That happens when the
   base branch removed or changed behaviour the task depends on, or when keeping both
   would change what the specs say. `git rebase --abort` first, so the branch is left
   as it was.
6. **Run the checks again**: the build, test and lint commands
   (`factory config --json` shows them), plus the checks of the building phase.
   - Fix a red result only when the integration with the base branch caused it (a
     renamed symbol, a changed signature, a moved file) and the fix does not change
     behaviour. Commit it on its own as `fix: adapt to <base-branch>`.
   - Anything else is a question for a human.
7. **Push**, only when the playbook says to: `git push --force-with-lease`, never a
   plain force. A rebase rewrites commits that may already be pushed.

If conflicts were resolved by hand (step 4 changed code, not only specs), say so in the
phase's summary: the factory and the reviewer must know that the merged result is new
code.
