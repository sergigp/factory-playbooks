# The plan still applies

A plan can wait in `ready to build` for days while the base branch moves. Before
building on it, rebase and check that what it describes is still true.

1. **Keep the old base.** `git fetch origin`, then
   `old=$(git merge-base HEAD origin/<base-branch>)`.

2. **Rebase.** Follow `rebase-on-base.md`. Do not push: publishing does it.

3. **Find what moved.** `git log --oneline $old..origin/<base-branch>` lists what
   landed since the plan was written. If nothing landed, the plan still applies: stop
   here.

4. **The plan still validates.** `openspec validate "<task>" --type change
   --no-interactive`. An `Archive would refuse this delta` line also counts as a
   failure, although the command exits with 0: the delta modifies or removes a
   requirement that is no longer in `openspec/specs/`.

5. **What the plan names is still there.** From `design.md` (`## Types & Signatures`,
   `## Call Stack`), list the files, modules, types,
   functions, routes and tables the plan builds on. For each,
   `git diff $old origin/<base-branch> -- <paths>` and read what changed:
   - Unrelated to what the plan uses (other functions in the same file, formatting,
     moved lines): fine.
   - Something the plan uses was renamed, removed, or changed its signature, its
     behaviour or its data: the plan no longer applies.

6. **Nothing landed that overlaps the change.** Read the titles of the changes archived
   since `$old` (`git diff --name-only $old origin/<base-branch> --
   openspec/changes/archive/`) and the specs they changed. A change that already
   built part of this one, or that contradicts its specs, means the plan no longer
   applies.

7. **Decide.**
   - Still applies: go on with building, and say in the summary what landed and why
     it does not affect the plan, in one line.
   - No longer applies: end the phase as a plan gap. For each problem the reason
     says, first and in terms of behaviour, what a human needs to decide: what the
     program did when the plan was written, what it does now, and what in the plan
     that breaks or leaves open ("the plan adds a retry to the import, but imports
     now run in a queue that already retries"). Then, for planning, the commit that
     caused it and the part of the plan it touches, so the plan can be revised
     without searching again. Never adapt the plan yourself, and never build around
     the difference.
