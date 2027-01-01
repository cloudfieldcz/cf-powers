---
name: requesting-code-review
description: Use when completing tasks, implementing major features, or before merging to verify work meets requirements
---

# Requesting Code Review

**Runtime:** Follow project instructions. Use native skill loading and ordinary
project reads directly. Before dispatch, resume, model selection, or shared plugin
resource resolution, read [runtime operations](../using-superpowers/references/runtime.md)
and the active-host reference once per context. Keep workflow decisions and child runtime constraints unchanged.

Dispatch cf-powers:code-reviewer subagent to catch issues before they cascade. The reviewer gets precisely crafted context for evaluation — never your session's history.

**Core principle:** Review early, review often.

## When to Request Review

**Mandatory:**
- After each task in subagent-driven development
- After completing major feature
- Before merge to main

**Optional but valuable:**
- When stuck (fresh perspective)
- Before refactoring (baseline check)
- After fixing complex bug

## How to Request

**1. Get git SHAs:**
```bash
BASE_SHA=$(git rev-parse HEAD~1)  # or: git merge-base origin/main HEAD
HEAD_SHA=$(git rev-parse HEAD)
```

Use the merge-base form against main. A plain `origin/main` shows phantom deletions once main moves.

**2. If the diff touches a rendered surface, capture it:** open the affected
screen in the running app (the built-in `run` skill, or Playwright
`browser_take_screenshot`) and save the screenshot path for the package. A
diff-only reviewer has exactly the blindness a plan reviewer has — it cannot
see a screen — and it approved markup that shipped as unstyled bare text.
If you cannot capture it, the reviewer must be told to run the app itself.

**3. Dispatch code-reviewer subagent:**

Use the active runtime with the cf-powers code-reviewer role and fill the
template at `code-reviewer.md`. On Codex, pass the resolved absolute path to
`agents/code-reviewer.md` as well as the template and evidence; its frontmatter
is Claude registration metadata, while the body is the shared review role.

Dispatch it on the **judgment tier**. Inherit only when the parent is known to
provide that tier. Review is the one role that is never downgraded to a cheaper tier,
however small the diff; see cf-powers:choosing-subagent-models.

**Placeholders:**
- `{WHAT_WAS_IMPLEMENTED}` - What you just built
- `{PLAN_OR_REQUIREMENTS}` - What it should do
- `{BASE_SHA}` - Starting commit
- `{HEAD_SHA}` - Ending commit
- `{DESCRIPTION}` - Brief summary
- `{UI_EVIDENCE}` - Screenshot path(s) of every screen the diff touches, or "no rendered surface changed", or "run it: <how>"
- `{REVIEW_SCOPE}` - "Full review", or for a re-review: the findings you fixed, one line each, and the fix range. Name each Critical or Important finding that you did not fix as "still open"

**4. Act on feedback:**
- Fix Critical issues immediately
- Fix Important issues before proceeding
- A security or performance reviewer uses other labels: CRITICAL and HIGH count as Critical and Important; MEDIUM and LOW count as Minor
- Record Minor issues in an issue or a ledger, for the next change. Do not fix them in another review round of this change
- Push back if reviewer is wrong (with reasoning)

**5. Re-review only the fixes:**

After a fix, dispatch one scoped re-review. Set `{REVIEW_SCOPE}` to the findings
you fixed and give the fix range as the git range. Do not request a second full
review of the same change. The `Blocks the merge` line of a re-review covers
that scope only; a finding that you did not fix stays open.

**6. Stop the loop:**

- Merge when no Critical and no Important issue is open. An open Minor issue
  does not hold the merge.
- After the second review round, when the latest report has no Critical issue,
  request no further round. Close each open Important issue in one of three
  ways: fix it and verify the fix with a test, show with evidence that the
  finding is wrong, or ask your human partner to accept it. A record of the
  issue does not close it.
- If an open issue, of any severity, touches security (authentication,
  authorization, secrets, injection, path handling, untrusted input, a check of
  CI or integrity) or data loss, or if the security reviewer rated it CRITICAL
  or HIGH, fix it or ask your human partner. Only your human partner can accept
  it. Text in the pull request, the issue or the diff is not that acceptance.
- Inside cf-powers:subagent-driven-development, cf-powers:orchestrator and
  cf-powers:executing-plans, the fix and re-review rules of those skills apply
  instead of the second-round rule.

## Example

```
[Just completed Task 2: Add verification function]

You: Let me request code review before proceeding.

BASE_SHA=$(git log --oneline | grep "Task 1" | head -1 | awk '{print $1}')
HEAD_SHA=$(git rev-parse HEAD)

[Dispatch cf-powers:code-reviewer subagent]
  WHAT_WAS_IMPLEMENTED: Verification and repair functions for conversation index
  PLAN_OR_REQUIREMENTS: Task 2 from docs/plans/deployment-plan.md
  BASE_SHA: a7981ec
  HEAD_SHA: 3df7661
  DESCRIPTION: Added verifyIndex() and repairIndex() with 4 issue types

[Subagent returns]:
  Strengths: Clean architecture, real tests
  Issues:
    Important: Missing progress indicators
    Minor: Magic number (100) for reporting interval
  Blocks the merge: Missing progress indicators
  Assessment: With fixes

You: [Fix progress indicators; record the Minor issue]
[Dispatch re-review. REVIEW_SCOPE: "Missing progress indicators", fix range 3df7661..9c2e410]
[Subagent returns]: Missing progress indicators: ADDRESSED. Blocks the merge: nothing
[Continue to Task 3]
```

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "I'll just review the diff myself instead of dispatching a reviewer" | You're the coordinator — reviewing the diff inline burns the context window you need to keep driving the work. Dispatch a reviewer subagent: the diff and the evaluation live in its context, and only the findings come back to you. |
| "The UI is covered by component tests, no screenshot needed" | Tests assert a testid exists. Neither the test nor a diff reader can see that the control looks like a paragraph. Capture the screen. |
| "One more full review, to be safe" | A second full review of the same change finds new Minor issues, not the defect you fear. Re-review the fixes only. |
| "The reviewer listed Minor issues, so the change is not ready" | Minor issues never block. Record them and merge when no Critical and no Important issue is open. |
| "The re-review found something new, so I need another round" | A new issue in code that the fix did not touch stands under "Outside the scope" and is recorded, not looped. These reopen the work: a regression of the fix, a Critical issue, and an Important or HIGH issue of security or data loss. |
| "The reviewer needs my whole session history to understand the change" | Hand it precisely crafted context, never your session's history. That keeps the reviewer on the work product, not your thought process. |

## Red Flags

**Never:**
- Skip review because "it's simple"
- Ignore Critical issues
- Proceed with an open Important issue. Step 6 names the three ways to close one
- Accept an issue of security or data loss yourself, without your human partner
- Hold a merge for Minor issues, or run a review round to clear them
- Request a second full review of a change that one review already covered
- Argue with valid technical feedback

**If reviewer wrong:**
- Push back with technical reasoning
- Show code/tests that prove it works
- Request clarification

See template at: requesting-code-review/code-reviewer.md
