---
name: shared/publish
phase: publishing
description: Rebases the task's branch, archives its OpenSpec change, pushes it, opens or updates its pull request with the verification report and the evidence the plan asks for, and reports the change's risk.
---

# shared/publish

## Applies to

- Repositories hosted on GitHub, with `gh` authenticated.
- Any language.
- Any plan format whose proposal says which evidence the pull request must carry.
  With an OpenSpec plan, that is `openspec/changes/<task>/proposal.md`, or
  `openspec/changes/archive/<date>-<task>/proposal.md` once it is archived.

## Inputs

Beyond what every playbook receives:

- The design's `## Review`, for its `Decided while building` and `Decided in
  verification` lines.
- The plan's proposal: the why, its `## Complexity` estimate, its `## Evidence`
  section (what the pull request must show) and, if present, its
  `## Manual checks for the reviewer`.
- The verification report: the output of `factory finding list <task> --markdown`.
  Paste it as it is; never write that section by hand.
- `gh pr view <task>`: shows the pull request if an earlier try of this phase already
  opened it.
- References, by a path relative to this file. Read each one whole at the step
  that names it:
  - `references/rebase-on-base.md`: bringing the branch up to date and resolving
    conflicts.
  - `references/pull-request-template.md`: the body's sections, when the repository
    has no template of its own.
  - `references/pull-request-evidence.md`: how evidence is produced, laid out and
    attached.

  If a reference cannot be read, do not improvise: that is a question for a human.

## Steps

1. **Bring the branch up to date.** Read `references/rebase-on-base.md` and follow
   it. When it runs the checks again, also run the checks of the building phase,
   unless an earlier try already archived the change: they need the change in
   `openspec/changes/<task>/`. Do not push yet: the archive comes first.

2. **Archive the change**, only with an OpenSpec plan.
   - Skip this step if `openspec/changes/<task>/` is gone and
     `openspec/changes/archive/*-<task>/` exists: an earlier try already archived
     it.
   - `openspec archive "<task>" --yes`. It validates the change, applies its spec
     deltas to `openspec/specs/` and moves it to
     `openspec/changes/archive/<date>-<task>/`. Never use `--no-validate` or
     `--skip-specs`.
   - Commit the result on its own, with nothing else in the commit:
     `chore(openspec): archive <task>`.
   - If the archive fails (validation, or a delta that no longer applies to the
     current specs), stop and ask a human. Never edit the specs or the change to
     make it pass.

3. **Push.** `git push -u origin HEAD`. After a rebase of a branch that was already
   pushed, `git push --force-with-lease`; never a plain force.

4. **Produce the evidence** the proposal's `## Evidence` asks for. Read
   `references/pull-request-evidence.md` first and follow it. What the proposal asks
   for decides what is produced: add a before and after from the base branch only
   when it helps a reviewer. If the proposal says "None", skip this step and leave
   the section out of the body.

5. **Write the body** in a temporary file outside the repository
   (`"$TMPDIR/pr-body.md"`). `gh pr create --body` ignores the repository's template,
   so build the body from one explicitly: `.github/pull_request_template.md` if the
   repository has it, otherwise `references/pull-request-template.md`. Fill each
   section with facts from the diff, the plan and what you ran; delete the sections
   that do not apply and every HTML comment.
   - **Why**: the problem, not the solution, from the proposal. Link the issue or the
     discussion if the proposal names one.
   - **What changes**: two to five bullets with decisions, trade-offs and non-obvious
     effects. Not the commit list.
   - **Evidence**: what "Produce the evidence" produced.
   - **How I verified it**: the commands you ran and their real result, and what you
     did not check. Never a check you did not do. Below it, the verification report,
     pasted with its own heading removed. One section, not two.
   - **Decided by the agent**: what was decided with nobody asked, one line each, in
     terms of behaviour: every finding of the verification report whose summary
     starts with `[decided]`, every `Decided while building` and `Decided in
     verification` line of the design's `## Review`, and each behaviour you chose when a rebase conflict
     could not keep both sides. Leave the section out when there is none.
   - The proposal's **manual checks for the reviewer**, as a checklist.
   - **Complexity**: one line, `**Level:** low / medium / high · <what makes it so>`.
     The level is how hard the change is to review, not a verdict. Start from the
     proposal's estimate and correct it by what was actually built.
   - **Deploy steps**: only if someone must do something by hand to ship the change
     (a query, a script, a flag, an environment variable, an external service). One
     numbered checkbox per action, in the order to run them: when to run it in bold
     (**Before merging:**, **After deploying:**), then where, and the exact command,
     query or flag in a code block. Never check a box yourself.
   - **Rollback**: the steps to undo the change in production, in order. If reverting
     is enough, only "Revert this pull request." If the change touches state outside
     the code (migrations, backfills, flags, queues, crons, external config,
     published events), write each step with the exact command, migration name or
     flag, and say what data is lost or kept. Read the migrations of the diff to
     write this; never guess them. If a part cannot be undone, say so and what to do
     instead.

   Write in plain, short sentences. The body always describes the current state of
   the whole pull request: never a commit log, never a "changes since last review"
   list. No authorship section, no AI attribution and no "Generated with" footer; if
   the repository's template has one, delete it.

6. **Create or update the pull request.**
   - The title is a Conventional Commits summary, `type(scope): summary`. If the
     repository restricts the scopes (a script, a config file or a CI check that
     validates the title), use one of them; otherwise a scope is optional.
   - No pull request yet: `gh pr create --base <base-branch> --title … --body-file …`,
     with `--attach` for each image or video as the evidence reference says. Not as a
     draft: the task is ready for review.
   - It exists: `gh pr edit --title … --body-file …`. Never open a second one. Start
     from the current body (`gh pr view --json body`), update the sections that
     changed, and keep what someone else wrote and the boxes someone already
     checked.
   - No `agent:*` label, whatever labels the repository has. No assignee unless `gh`
     runs with a person's own credentials (`--assignee @me`).

7. **Wait for CI** on the pushed commit. Right after creating the pull request there
   may be no checks yet: wait until `gh pr checks` lists some (or a minute passes
   with none, which means the repository has no CI), then `gh pr checks --watch`. Red
   CI caused by the change is fixed here only when the fix is mechanical (formatting,
   a lint the local checks do not run); commit, push and wait again. Anything else is
   a question for a human.

8. **Report the risk of the change** with the outcome, so the factory can choose the
   route (merged alone, or wait for a person's approval):

   ```bash
   factory report <task> done --complexity <low|medium|high> \
     --complexity-reason "<what makes it so>" [--deploy-steps] [--manual-rollback]
   ```

   - `--complexity` and its reason are the ones of the body's **Complexity** line.
   - `--deploy-steps` when the body has a **Deploy steps** section.
   - `--manual-rollback` when the **Rollback** needs more than "Revert this pull
     request."
   - When unsure between two levels, report the higher one. Never lower a level to
     let the pull request merge alone.

## Results

The pull request is open against the base branch, from a rebased and pushed branch
with the OpenSpec change archived, and CI is green.

Never a draft, never a second pull request, never a merge: the factory merges when
the route allows it.

## When to stop for a human

- No remote, or no permission to push or to open the pull request.
- Evidence that cannot be produced, or cannot be attached.
- Whatever a step or a reference calls a question for a human: a rebase conflict or
  red checks it cannot settle, a failed archive, CI that stays red.
