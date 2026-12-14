# From review findings to recorded findings

What a verification audit does with what its passes found, for any language: merge,
route to a lane, assess the risk, verify, apply what is safe, and record the rest in
the factory's words. The playbook that sent you here runs the passes and names the
conventions, the mutation tool and the checks.

**Goal: minimise the human's cognitive load.** Everything that can be fixed without
changing behaviour, and that tests protect, is fixed by the audit. So is every defect
the audit is sure about, whatever its severity. Only findings that need a judgement
call reach a human, each with a risk assessment that makes the
decision fast. Never pad the findings: an honest short list beats a thorough-looking
one.

## 1. Dedup and route every finding to a lane

Merge duplicates first: passes overlap. Merge by file and area, keep the finding with
the most information and the highest-risk category
(`correctness` > `contract` > `convention` > `simplification`).

| category | lane |
|---|---|
| `correctness`, `contract`, `scope-drift`, `flaky-test` | **decide**: behaviour findings. The audit fixes the ones it is sure of (section 4); a human judges the rest |
| `convention`, `simplification` | **auto-fix**: behaviour-preserving, applied if the gates pass |
| `test-gap` | **auto-test**: a test is added if the behaviour matches the design |
| `no-contract` | **plan-gap**: the plan is not usable as a contract |

Before routing a `contract` finding, read the `Decided while building` lines of the
design's `## Review`. A deviation one of them records is not a finding when its
reason holds and the detail is incidental. When the detail was binding, it is a
decide finding like any other, and its summary names the line.

## 2. Risk-assess the decide lane

Every decide finding carries this assessment. Reject a finding whose fields are
missing or contradict each other.

```
what:        <defect>. Trigger: given <state>, when <event>, then <outcome>
likelihood:  L3 routine | L2 realistic | L1 contrived
impact:      I3 permanent/silent | I2 recoverable | I1 cosmetic
self_heals:  auto (next run/retry) | manual (restart, re-create, delete) | never
consequence: <max 2 sentences>
confidence:  confirmed | plausible
severity:    <derived, see matrix>
action:      code-fix | design-fix | plan-gap | undecided
```

- **Trigger is mandatory.** It must be concrete enough to become a failing test. If
  you cannot write one, it is a smell, not a defect: cap severity at `medium`.
- **Likelihood is expected frequency in a running deployment over its lifetime**, not
  how hard it is to reproduce on purpose.
  - `L3 routine`: normal path, common input, every run or request.
  - `L2 realistic`: one specific but plausible condition (a restart mid-task, an
    upstream error, a particular state). Will happen over months.
  - `L1 contrived`: several independent unlikely conditions at once, or a state the
    code cannot reach.
- **Impact is about recoverability, not visibility.**
  - `I3 permanent/silent`: data loss or corruption, wrong state persisted, manual
    repair needed, or nobody is told.
  - `I2 recoverable`: a visible error or failed task; a retry or restart fixes it.
  - `I1 cosmetic`: log noise, wasted work, an ordering nit.
- **Consistency**: `self_heals: auto` means impact is at most `I2`.
  `self_heals: never` with persisted state means `I3`.
- **Confidence** is set by section 3, never self-reported by the pass that found the
  issue. `plausible` caps severity at `medium`.
- **Severity matrix** (likelihood × impact), never assigned by feel:

  | | I3 | I2 | I1 |
  |---|---|---|---|
  | L3 | critical | high | medium |
  | L2 | critical | high | low |
  | L1 | high | low | low |

- **Action**: `code-fix` when the design is right and the code is wrong;
  `design-fix` when a `contract` deviation is only in the how (the specs and the
  `## Test Plan` hold, the code is reasonable, `## Types & Signatures` or
  `## Call Stack` is what is out of date), or when a spec scenario or a test of
  `## Test Plan` differs from the code only in an incidental detail (see "When the
  plan turns out wrong" of the plan's contract); `plan-gap` when the deviation changes
  what the program does and looks intentional or reasonable (the plan missed a
  case), which includes every `scope-drift`; `undecided` when it could go either
  way.

## 3. Verify the decide lane independently

The pass that found an issue is the worst judge of whether it is real. For every
decide finding above `low`, check it adversarially with a fresh view (a new subagent
per finding when you can start them, the strongest model at high effort; otherwise
yourself, after the other passes): trace the real code path from `given` to `then`,
or write a failing test without committing it.

The result is `confirmed` with the evidence, `plausible` with what could not be
established, or `false-positive` with why. A false positive is dropped and not
recorded; `plausible` re-derives the severity with its cap. Delete the scratch tests
afterwards.

## 4. Execute the automatic lanes

**Fix the confirmed defects first.** A known defect does not wait for a human to say
"fix it". A decide finding is fixed here, at any severity, when all of this holds:

1. **You are sure what is right**: `confidence: confirmed` and `action: code-fix`.
   The specs, the design or the Test Plan say what the program should do; you are
   not choosing it.
2. **A test shows it**: a test that reproduces the trigger fails before the fix.
3. **The fix is small and inside the change**: no new type, port, dependency,
   migration or public signature, and no assertion of an existing test changed.
4. **Still green**: the checks the playbook names pass after it.

Write the test, see it fail, fix, and commit the test with the fix. When a condition
fails, the finding is `needs-decision`, and its risk says which condition failed. A
`scope-drift` or `flaky-test` finding, and any with action `plan-gap` or `undecided`,
always is: those are choices about what the program should do, not defects.

A `design-fix` finding is settled here too: correct the plan (`design.md`, or the
scenario in the change's specs and the test's line in `## Test Plan`) to what the
code does, as "When the plan turns out wrong" of the plan's contract says, with its
`Decided in verification` line, and commit it. No test and no code change.

The other two lanes only ever produce behaviour-preserving, test-protected diffs,
which is why they do not wait for a human either.

**Auto-test next**, since it raises the coverage the auto-fix gates rely on. Follow
the testing conventions. For each `test-gap` finding:

- A mutant on logging, a trivial getter or similar non-behaviour: drop it.
- The behaviour the mutant touches matches `design.md`: write a test that kills the
  mutant.
- It does not match: do **not** pin it. Reclassify it as `correctness`, fill the
  assessment, decide lane.

Commit the added tests.

**Auto-fix last.** Each `convention` or `simplification` finding is applied only if
all four gates pass; the first failing gate is noted and the finding skipped:

1. **Protected by tests**: no surviving mutant from the mutation pass (before the
   tests added above) in the code being changed. Unprotected code is never refactored
   automatically. When the mutation pass did not run, this gate fails for every
   finding.
2. **No existing test edited**: the fix may add tests but must not change an
   assertion that is there before the fix, whether this task wrote it or an earlier
   one. Needing to means behaviour changed: skip it and reclassify it as a decide
   finding. A finding that is about a test's own assertion (it asserts nothing, or
   the wrong thing) is not an automatic fix: it is a `test-gap`.
3. **Not a decision**: not on the conventions' list of deliberate deviations, not a
   type or signature named in `design.md` (that is a plan gap, not a fix), and the
   resulting code follows the conventions.
4. **Still green**: the checks the playbook names pass after the fix.

Gates 1 to 3 are checked per finding. Gate 4 is batched: apply every finding that
passed 1 to 3, one editor at a time, and run the checks once. Green: all applied.
Red: revert all, then re-apply one at a time with the checks after each, skipping the
ones that fail.

Commit the fixes that were applied.

## 5. Record every finding that survived

With `factory finding add`, in the factory's words:

| From | Severity | Category | Status |
|---|---|---|---|
| auto-fix lane (`convention` or `simplification`), applied | `low` | `conventions` | `fixed` |
| auto-fix lane, skipped at a gate | `low` | `conventions` | `left`, with the gate in the summary |
| auto-test lane, test added | `medium` | `tests` | `fixed` |
| auto-test lane, could not be killed within the conventions | `medium` | `tests` | `needs-decision` |
| decide lane, fixed by the audit (the code, or the design for `design-fix`) | from the matrix | see below | `fixed`, summary starts with `[decided]` |
| decide lane, `critical`, `high` or `medium`, not fixed by the audit | from the matrix | see below | `needs-decision` |
| decide lane, `low` | `low` | see below | `left` |
| `no-contract` | `high` | `plan` | `plan-gap` |

- Decide-lane categories: `correctness` and `flaky-test` are `correctness`;
  `contract` and `scope-drift` are `plan`.
- Start the summary with the audit's own category in brackets when it is narrower
  than the factory's: `[scope-drift] retries failed imports, which no spec asks for`.
  A `scope-drift` finding is about behaviour nobody planned, never about a file
  being absent from the design.
- A `[decided]` summary says, in terms of behaviour and not of code, what the
  program did wrong and what it does now:
  `[decided] an import that failed halfway was shown as done; it now shows as failed`.
  Publishing lists these in the pull request, so the human sees what was decided
  without them.
- A `needs-decision` summary is written the same way: what the program does wrong,
  as someone using it would see it.
- For `needs-decision`, the risk is the assessment in one line:
  `L2 realistic · I3 permanent · self-heals: never · confirmed. Trigger: given …, when …, then …. If left: …`.
- A `low` decide finding recorded as `left` has no risk field: put the trigger in its
  summary, in one clause.
- The recommendation is `fix` for action `code-fix`. For action `plan-gap` it is
  `plan`: the code is right and the plan is what must change, and the risk says what
  the plan says today and what it would take to bring the code back to it instead.
  Never recommend `leave` for a plan that contradicts the code: left like that, the
  plan is kept as a record of behaviour the code does not have. For `undecided`,
  recommend what is cheaper to undo.
- A real defect that the change did not introduce (it is in code the patch does not
  touch) is not this task's to fix: record it as `left`, `low`, with `[pre-existing]`
  at the start of its summary, so a human sees it and can overrule.
- A test gap found by reading, with no surviving mutant behind it, goes through the
  auto-test lane like one found by a mutant.
- A false positive is not recorded. Nothing else is dropped: a `low` finding is
  recorded as `left`, not hidden.
- Never record again something that is already there as `fixed` or `left`: a human or
  an earlier round settled it.

## When the task comes back with decisions

Findings a human decided to fix are `to-fix`. Apply each one directly, minimal and
scoped to the finding, without unrelated cleanup, run the gate-4 checks and commit.
Do not run the passes again. A human may also have overruled a finding you left: it
is `to-fix` like any other. If a fix leaves something new behind (a surviving mutant
outside the decided scope, a new deviation), record it as a new finding by the table
above.
