# The plan still applies

A plan can wait in `ready to build` for days while the base branch moves. Before
building on it, check that what it describes is still true. Building follows this
right after it rebases.

1. **Find what moved.** Before rebasing, keep the old base:
   `old=$(git merge-base HEAD origin/<base-branch>)`. After the rebase,
   `git log --oneline $old..origin/<base-branch>` lists what landed since the plan was
   written. If nothing landed, the plan still applies: stop here.

2. **The plan still validates.** `openspec validate "<task>" --type change
   --no-interactive`. A spec delta that modifies or removes a requirement which is no
   longer in `openspec/specs/` fails here.

3. **What the plan names is still there.** From `design.md` (`## Types & Signatures`,
   `## Call Stack`) and the proposal's `## Impact`, list the files, modules, types,
   functions, routes and tables the plan builds on. For each,
   `git diff $old origin/<base-branch> -- <paths>` and read what changed:
   - Unrelated to what the plan uses (other functions in the same file, formatting,
     moved lines): fine.
   - Something the plan uses was renamed, removed, or changed its signature, its
     behaviour or its data: the plan no longer applies.

4. **Nothing landed that overlaps the change.** Read the titles of the changes archived
   since `$old` (`git diff --name-only $old origin/<base-branch> --
   openspec/changes/archive/`) and the specs they changed. A change that already
   built part of this one, or that contradicts its specs, means the plan no longer
   applies.

5. **Decide.**
   - Still applies: go on with building, and say in the summary what landed and why
     it does not affect the plan, in one line.
   - No longer applies: end the phase as a plan gap
     (`factory report <task> plan-gap --reason "…"`). The reason names each problem
     with the commit that caused it and what in the plan it breaks, so planning can
     revise the plan without searching again. Never adapt the plan yourself, and
     never build around the difference.
