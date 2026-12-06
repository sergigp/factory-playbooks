## 🛠️ What

<!-- What the pull request does, in 1 or 2 sentences. Not the commit list. -->

## 🧩 Complexity

<!-- How hard the change is to review, and what makes it so: "medium · a new endpoint, use case and table". -->

**Level:** low / medium / high · 

## 🎯 Why

<!-- The problem or goal in 1–3 plain sentences. Link the issue or the discussion. -->

## 🤖 Decided by the agent

<!-- What the agent decided with nobody asked, one line each, in terms of behaviour: defects it fixed in verification, corrections to the design, behaviour it chose in a rebase conflict. Delete this section if there is none. -->

-

## 📸 Evidence

<!--
Show the change that "What" describes, not a side effect of it. For a fix, the "before" with the failure matters most.
Start with one line that tells where each side comes from (base commit, branch, environment, URL or state, shared input). Then the main change first, then scenarios and variants. Each block: a ### heading and one sentence that tells what to look at.
- Visual change (UI, pages, emails, copies, OG images…): screenshots of desktop (1440 px) and mobile (390 px), before and after, with the same viewport and crop. Emails: render the template with sample params before and after.
- Flows: a short video or GIF with a visible cursor and clicks, about 1 s of pause after each action, and one sentence with its steps and duration.
- Behavior without a visual change (agent tools, API endpoints, scripts…): the same input before and after, and the output of each side (tool call and returned JSON, request and response, command and output) in code blocks.
- Architecture change: a Before and an After Mermaid diagram, one above the other (flowchart TD for decisions, sequenceDiagram for the order of calls, flowchart LR for dependencies). Green is added, red dashed is removed, amber is changed.
Add as many blocks as the change needs. Delete this section if nobody can observe the change outside the tests and the architecture does not change (YAML, config, CI, docs, tests…).
-->

|             | Before | After |
| ----------- | ------ | ----- |
| **Desktop** |        |       |
| **Mobile**  |        |       |

<!-- Only if the plan has manual checks for the reviewer: a checklist, under this heading. -->

### Manual checks

- [ ]

<!-- The verification report, pasted as it is, folded. Delete the block if there is no report. -->

<details>
<summary>Verification report</summary>

</details>

## 🚀 Deploy steps

<!--
Only if someone must do something by hand to ship this pull request. Delete this section otherwise.
One numbered checkbox per step, in order. Each step says when to run it, where, and the exact command, query or flag.
Whoever runs a step checks its box. Merge only when every "Before merging" box is checked.
-->

1. [ ] **Before merging:** run in production:
   ```sql

   ```
2. [ ] **After deploying:**

## ↩️ Rollback

<!--
How to undo this pull request in production, as steps in order.
- Code only: "Revert this pull request."
- Feature flag: name the flag and the value that turns the change off.
- Database migration, backfill, queue, cron or external config: write each step with the exact command or migration name, and say what data is lost or kept. For example:
  1. Run the down migration `20261117_create_course_review` (drops the `course_review` table and its rows).
  2. Revert this pull request.
- If it cannot be undone (data deleted, emails sent, event consumed by other services), say so and write what to do instead.
-->

- 
