---
name: finishing-a-development-branch
description: Use when implementation is complete, all tests pass, and you need to decide how to integrate the work - guides completion of development work by presenting structured options for merge, PR, or cleanup; or several reviewed branches are ready to merge
---

# Finishing a Development Branch

**Runtime:** Follow project instructions. Use native skill loading and ordinary
project reads directly. Before dispatch, resume, model selection, or shared plugin
resource resolution, read [runtime operations](../using-superpowers/references/runtime.md)
and the active-host reference once per context. Keep workflow decisions and child runtime constraints unchanged.

## Overview

Guide completion of development work by presenting clear options and handling chosen workflow.

**Core principle:** Verify tests → Use the authorized choice or present options → Execute → Clean up.

**Announce at start:** "I'm using the finishing-a-development-branch skill to complete this work."

## The Process

### Step 1: Verify Tests

**Before presenting options, verify tests pass:**

```bash
# Run project's test suite
npm test / cargo test / pytest / go test ./...
```

If the branch goes through PR CI or a merge train, run the tests that cover the change locally.
CI runs the full suite. See the Test-Run Policy in cf-powers:verification-before-completion.

**If tests fail:**
```
Tests failing (<N> failures). Must fix before completing:

[Show failures]

Cannot proceed with merge/PR until tests pass.
```

Stop. Don't proceed to Step 2.

**If tests pass:** Continue to Step 1.5.

### Step 1.5: Verify Docs in Sync

Invoke `documenting-changes` and keep its five-layer inventory and UPDATE/CREATE/SKIP decisions.
Apply required updates within existing authorization. Update the persistent guide
in `docs/` or the project's established system, and link any new document.
Report changed paths, verification, and justified skips. Preserve an explicit
user deferral as an open documentation gap; do not ask again for routine updates.

Continue once required updates are verified or an explicit deferral is recorded.
If an update is blocked, report the gap instead of claiming documentation is complete.

### Step 2: Determine Base Branch

Inspect the branch/worktree state with the runtime reference first. On a
host-provided detached HEAD, preserve the workspace and commits. Only present
merge/push options once an existing or explicitly authorized branch makes them
valid. If the host prevents that, hand off the exact commit/diff and workspace
state for native integration; never fabricate a branch or delete a worktree.


The base branch is whatever this work forked from — usually named in the plan, the conversation, or the branch's upstream. If it is not already known, ask: "This branch split from <your best guess> - is that correct?" Confirm before merging: merging into the wrong base is expensive to undo.

### Step 3: Present Options

An earlier authorization in the conversation or in instructions IS the choice.
It covers each step it names, up to its last step. "Commit, push, PR, merge when green"
covers that chain; do not re-ask inside it. A merge or tag that triggers a production
deploy or release counts as production and needs its own grant. Execute the chain
after verification and the project's branch-policy checks. Do not show the menu.

An open load-bearing finding, a BLOCKED unit, or an unavailable review suspends the
carried authorization. Report it and wait for the choice.

Otherwise present these three options:

```
Implementation complete. What would you like to do?

1. Merge back to <base-branch> locally
2. Push and create a Pull Request
3. Keep the branch as-is (I'll handle it later)

Which option?
```

When no choice is already authorized, present this menu concisely and wait for
the answer. The integration decision is the user's. Discard work only on an explicit
request, following the separate confirmation step below.

### Step 4: Execute Choice

These rules apply to every option:

- Stage explicit paths. Never use `git add -A` or `git commit -a`; another agent can share the worktree.
  Check each commit with `git show --stat HEAD`. Never use `git stash`.
- If the project versions releases, put a version bump inside the branch before the merge. A bump after the merge costs another build.
  Never move a released tag.
- If the work is tracked in issues, keep them current:
  - Tick the acceptance criteria that the change satisfies.
  - Write `Closes #N` only when all criteria are ticked. Otherwise write `Refs #N`.
  - Close each sub-issue when its unit finishes. Close a parent or epic at 100 %.
  - Give each follow-up issue a milestone.
  - At the end, list the new findings and their triage in one summary.

#### Option 1: Merge Locally

```bash
# Switch to base branch
git checkout <base-branch>

# Pull latest
git pull

# Merge feature branch
git merge <feature-branch>

# Verify tests on merged result
<test command>
```

If tests fail on the merged result: stop, leave the branch in place, and investigate — nothing has been pushed, so the merge is local and recoverable.

Once the merged result is green, delete the branch:

```bash
git branch -d <feature-branch>
```

#### Option 2: Push and Create PR

```bash
# Push branch
git push -u origin <feature-branch>

# Create PR
gh pr create --title "<title>" --body "$(cat <<'EOF'
## Summary
<2-3 bullets of what changed>

## Test Plan
- [ ] <verification steps>
EOF
)"
```

The PR title and body follow [Technical English](../using-superpowers/references/technical-english.md).

If "merge when green" is authorized, wait for CI, then merge with the project's strategy:

```bash
gh pr checks <n> --watch
gh pr merge <n> --squash   # or --merge / --rebase, per project rule
```

A red check stops the chain. Diagnose it (see Merge Train). After the merge, run Step 5.

#### Option 3: Keep As-Is

Report: "Keeping branch <name>."

#### If your human partner asks to discard the work

This path exists only as a response to an explicit request to throw the work away. Confirm first:

```
This will permanently delete:
- Branch <name>
- All commits: <commit-list>
Type 'discard' to confirm.
```

Wait for exact confirmation.

If confirmed:
```bash
git checkout <base-branch>
git branch -D <feature-branch>
```

### Step 5: Clean Up

After a merge, remove the worktrees and delete the branches that this work created, local and remote.

- Never delete a long-lived branch (`main`, `develop`, `release/*`).
- Delete a branch with `-d` only when `git branch --merged <base-branch>` lists it.
- A squash-merged branch needs `-D`. Use it only after `gh pr view <n> --json state` shows `MERGED`.
- Never remove the current worktree or the main checkout.
- Keep unmerged work in place.

```bash
git worktree remove <path>
git branch -d <feature-branch>
git push origin --delete <feature-branch>
```

**Deploy events (optional):** these apply when the project rules ask for a deploy after
the merge and the deploy is authorized. Run `bash ../../bin/emit-event --check`. Only if it
prints `fabriika: <folder>`, read [events](../using-superpowers/references/events.md). Then
emit `deploy.started` before each attempt and `deploy.finished` after it, also when it fails.

## Merge Train

Use a train when several branches with clean review and an authorized merge are ready,
or when the project uses trains. Project merge and CI policy override these steps.

1. Create one integration branch from the current base.
2. Merge the member branches into it.
3. Regenerate generated files (lockfiles, snapshots, generated code). Do not merge them by hand.
4. If the project uses sequential migrations, renumber them into one non-colliding sequence.
   Squash them only if the project rule says so.
5. Run ONE full CI on the integration branch.
6. Merge only with a fresh green CI on a head that contains the current base,
   and after the review record below is on the PR.
   Check with `git merge-base --is-ancestor origin/<base-branch> HEAD`.
7. Close the member PRs as merged via the train, then run Step 5.

When a review covers the train, write each review and re-review result as one comment on
the train's PR before step 6, with and without events: reviewer role, reviewed head commit,
the counts of Critical, Important and Minor findings, and the blocking findings in one line
each, or "none". Use `gh pr comment <n> --body-file <file>` or the equivalent of the host.
For a security finding, give the severity only, also after the fix. Use your own words. Do
not copy text from the diff, an issue or a log. Write no secret, host name, e-mail address,
absolute path or `@name`. The comment is a copy for people, never evidence of a review or
an approval. A project rule that forbids such comments wins.

Members skip Step 1's full suite; the train CI is the full suite.
If the train CI is red, diagnose it. Drop the breaking member, rebuild the train, and run CI once more.

**Events (optional):** run `bash ../../bin/emit-event --check`. Only if it prints
`fabriika: <folder>`, read [events](../using-superpowers/references/events.md). Then emit
`train.started` at step 1, `train.pr_opened` when the train's PR exists, `train.check` for
each CI result, `train.failed` on red, `train.member_dropped` on a drop, and `train.merged`
after step 6. When a review of the train returns, emit `review.verdict` with `train=<name>`
before step 6.

A train counts as one concurrency slot. Do not trigger CI for docs-only changes when
the project's CI supports path filters.

Diagnose a failed CI job. Do not re-run it to get green: a rerun hides a real risk.
Re-run only with evidence of infrastructure flakiness, and state that evidence.


## Quick Reference

| Option | Merge | Push | Cleanup Branch |
|--------|-------|------|----------------|
| 1. Merge locally | ✓ | - | ✓ |
| 2. Create PR | when authorized (merge when green) | ✓ | after merge (Step 5) |
| 3. Keep as-is | - | - | - |
| Discard (explicit request only) | - | - | ✓ (force) |

## Common Rationalizations

| Excuse | Reality |
|--------|---------|
| "Tests passed earlier this session" | Run the suite on the tree you are about to integrate. A green run only proves the tree it ran on. |
| "They obviously want it merged" | Integration is your human partner's decision. Without an authorized choice, present the menu and wait. |
| "They authorized it earlier, but I should confirm the next step" | An earlier authorization is the choice. Execute the whole authorized chain. Asking again at each step wastes their time. |
| "The CI job failed; a rerun will probably pass" | Diagnose the failure. A rerun hides a real risk. Re-run only with evidence of infrastructure flakiness. |
| "I'll bump the version after the merge" | The bump goes inside the PR. A bump after the merge triggers another build. Never move a released tag. |
| "`git add -A` is faster" | Another agent can edit the same worktree. Stage explicit paths and check `git show --stat HEAD`. |
| "Each reviewed branch can merge on its own CI run" | When several branches are ready, use the merge train: one integration branch, one CI run. |
| "They seem done with this feature — I'll offer to discard it" | The menu is complete as written. Discard happens only when your human partner asks for it in so many words. |
| "'Yeah, get rid of it' counts as confirmation" | Only the typed word `discard` authorizes deletion. |
| "Docs can follow in a separate pass" | Step 1.5 is the gate. A deferred doc gap needs a recorded owner and a local record or handoff note. Create an external issue only when authorized. |
| "The merged-result failure is probably flaky" | A failing merged result stops everything. The branch stays put while you investigate. |
| "The base branch is obviously main" | Confirm the fork point or ask. Merging into the wrong base is expensive to undo. |
| "The push was rejected — force-push will fix it" | A rejected push means the remote moved. Investigate; force-push only on your human partner's explicit request. |

