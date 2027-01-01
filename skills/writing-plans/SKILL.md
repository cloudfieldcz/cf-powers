---
name: writing-plans
description: Use when implementation needs dependency ordering, shared interface decisions, or a durable handoff; also for explicit plan requests. Skip mechanical tasks with obvious ordering.
---

# Writing Plans

**Runtime:** Follow project instructions. Use native skill loading and ordinary
project reads directly. Before dispatch, resume, model selection, or shared plugin
resource resolution, read [runtime operations](../using-superpowers/references/runtime.md)
and the active-host reference once per context. Keep workflow decisions and child runtime constraints unchanged.

## Overview

A plan records **decisions the implementer cannot cheaply re-derive**: the order that keeps the tree green, the files two units both touch, the exact contract between units (names, signatures, payload shapes), values copied verbatim from the spec, and the specific trap in this codebase that will bite them. Everything the implementer would arrive at on their own by reading the surrounding code is **transcription**. Cut it.

Assume a skilled developer who knows almost nothing about our toolset or problem domain, who runs cf-powers:test-driven-development on their own, and who makes a reasonable choice wherever the plan leaves one open. The plan tells them what to build and what must not be got wrong; it does not do the work for them in Markdown.

**Announce at start:** "I'm using the writing-plans skill to create the implementation plan."

**Language:** plans follow [Technical English](../using-superpowers/references/technical-english.md). The implementer is often a subagent; a sentence with two readings becomes a wrong implementation.

**Context:** The user manages their own branches. Verify a feature branch before starting, or use a host-provided detached
worktree via the runtime reference. On main/master, obtain the user's branch
choice before writing unless they already explicitly authorized work there.
Preserve their workspace choice.

**Events (optional):** run `bash ../../bin/emit-event --check`. Only if it prints a folder,
read [events](../using-superpowers/references/events.md) and emit `step.started`
(`step=plan`) now and `step.finished` (`step=plan`, result) at the Execution Handoff.

**IMPORTANT:** The index file is the central orchestration point. Each unit plan must be self-contained — an executor should be able to pick up any single plan file and implement it without reading other plans.

## Plan Budget

A plan is shorter than the code it describes: **at most a third of the production lines you expect the unit to add.** A unit that will add ~200 lines of code gets a **30-60 line** plan. Count before you save.

**Stop rule:** if your plan is longer than the diff will be, you are writing the implementation twice. Stop and cut it.

**Why:** a plan that contains the code is the implementation written once in Markdown and again in the editor by the same model, then deleted before the squash. One feature of 2 370 production lines carried 7 716 lines of plans — the largest line item on its branch, and none of it shipped.

## Units Are Vertical Slices

A unit (one plan file — a "phase" in the index) is a **user-visible capability end to end**: its validation, storage, endpoint and UI together, not a layer. The layers of one capability are reviewed and shipped together, so they are planned together.

**The split test:** if two units cannot be worked by two agents at the same time because they touch the same files, they are one unit. A shared-file table in a plan index is not a coordination aid — it is proof the split was wrong. Merge and re-plan.

**Default low.** Prefer 3 units over 12. Each extra unit costs a plan document, a review pass, a dispatch, a verdict and a status commit; split only where it buys real parallelism or a genuinely separate review gate. **Why:** a twelve-unit index split by layer (validation / columns / GraphQL / boot API / theme / context / page / …) had to list four groups of units sharing files. Nothing ran concurrently, and the split bought twelve rounds of overhead for what was three slices of work.

The analysis document's phases are a proposal, not the unit list. Apply the split test to them before creating plan files.

## Multi-Phase Features

When the work has more than one unit, create **one plan file per unit** plus an **index file**:

```
docs/plans/YYYY-MM-DD-<feature-name>-plan-index.md    ← orchestration dashboard
docs/plans/YYYY-MM-DD-<feature-name>-plan-1-<phase>.md ← phase 1 tasks
docs/plans/YYYY-MM-DD-<feature-name>-plan-2-<phase>.md ← phase 2 tasks
docs/plans/YYYY-MM-DD-<feature-name>-plan-3-<phase>.md ← phase 3 tasks
```

For a single-unit feature, skip the index and create a single plan: `docs/plans/YYYY-MM-DD-<feature-name>-plan.md`

### Index File Structure

```markdown
# [Feature Name] — Plan Index

**Source:** `docs/plans/YYYY-MM-DD-<feature-name>.md` (design + analysis)

**Created:** YYYY-MM-DD

## Phases

| # | Phase | Plan File | Status | Dependencies |
|---|-------|-----------|--------|--------------|
| 1 | <phase name> | [plan-1-<phase>.md](./YYYY-MM-DD-<feature-name>-plan-1-<phase>.md) | ⬚ Not started | — |
| 2 | <phase name> | [plan-2-<phase>.md](./YYYY-MM-DD-<feature-name>-plan-2-<phase>.md) | ⬚ Not started | Phase 1 |
| 3 | <phase name> | [plan-3-<phase>.md](./YYYY-MM-DD-<feature-name>-plan-3-<phase>.md) | ⬚ Not started | Phase 1 |

**Status legend:** ⬚ Not started · 🔨 In progress · ✅ Complete · ⏸ Blocked

## Notes

- Phases with no dependency between them can be executed in parallel; if two phases share a file, they are one phase
- Each phase plan is self-contained and can be executed independently via executing-plans or subagent-driven-development
- Status cells are updated inside the phase's own last commit or once per batch — never in a commit of their own
```

## File Structure

Before defining tasks, map out which files will be created or modified and what each one is responsible for. This is where decomposition decisions get locked in.

- Design units with clear boundaries and well-defined interfaces. Each file should have one clear responsibility.
- You reason best about code you can hold in context at once, and your edits are more reliable when files are focused. Prefer smaller, focused files over large ones that do too much.
- Files that change together should live together. Split by responsibility, not by technical layer.
- In existing codebases, follow established patterns. If the codebase uses large files, don't unilaterally restructure - but if a file you're modifying has grown unwieldy, including a split in the plan is reasonable.

## Task Granularity

A task is the smallest deliverable a fresh reviewer could reject while approving its neighbour. Fold setup, configuration, scaffolding and documentation into the task whose deliverable needs them.

A task states five things: what it delivers, which files, the contract it produces for later tasks, how it is verified, and the trap. Nothing else. Red-green-commit is the implementer's loop and already lives in cf-powers:test-driven-development — a plan does not enumerate "write the failing test / run it / implement / run / commit" per task. Those five lines, repeated twelve times, are the bulk of every oversized plan.

## Plan Document Header

**Every plan MUST start with this header:**

```markdown
# [Feature Name] — Phase N: [Phase Name]

> **For agentic workers:** REQUIRED SUB-SKILL: Use cf-powers:subagent-driven-development or cf-powers:executing-plans (inline), as the handoff chose, to implement this plan task-by-task. Tasks use checkbox (`- [ ]`) syntax for tracking.

**Goal:** [One sentence describing what this phase builds]

**Architecture:** [2-3 sentences about approach]

**Tech Stack:** [Key technologies/libraries]

**Analysis:** [`YYYY-MM-DD-<feature-name>.md`](./YYYY-MM-DD-<feature-name>.md) — the design this plan implements

**Index:** [`plan-index.md`](./YYYY-MM-DD-<feature-name>-plan-index.md)

## Global Constraints

[The spec's project-wide requirements — version floors, dependency limits,
naming and copy rules, platform requirements — one line each, with exact
values copied verbatim from the spec. Every task's requirements implicitly
include this section.]

## Scope Decisions

[Include this section only when the approved design omits a capability on purpose.
Copy each omission, why the remaining outcome is safe, and the condition for
revisiting it. Never omit authorization, data integrity, secrets, necessary
recovery, or basic usability.]

## Review Focus

[At most 5 lines. Each line names an input or a failure mode that the spec
implies but no task's tests exercise, and the behavior a reasonable person
expects. Put the most likely first. Spec silence on an input does not permit
the program to break on it. For each line, add the test that pins it to the
task that owns the code. Write "None found" if you checked and found none.]

---
```

For single-phase plans (no index), omit the **Index:** line and the "Phase N:" from the title. Keep the **Analysis:** line either way — the plan argues from the analysis, so the analysis travels with it. Executors read both, and cf-powers:subagent-driven-development resolves plan conflicts against the analysis rather than guessing. A plan whose analysis is unreachable makes every conflict a coin flip.

## Task Structure

````markdown
### Task N: [Component Name]

- [ ] **Delivers:** [one sentence — the capability this task adds, as the user or the next task sees it]

**Files:**
- Create: `exact/path/to/file.py`
- Modify: `exact/path/to/existing.py:123-145`
- Test: `tests/exact/path/to/test.py`

**Interfaces:**
- Consumes: [what this task uses from earlier tasks — exact signatures]
- Produces: [what later tasks rely on — exact function names, parameter
  and return types. A task's implementer sees only their own task; this
  block is how they learn the names and types neighboring tasks use.]

**Decisions:** [only what is non-obvious and expensive to get wrong — a
schema, a migration, a limit or regex copied from the spec, a security
constraint. Code appears here only when a sentence cannot carry it.]

**Trap:** [the one thing in this codebase that will bite, e.g. "`TerraButton`
is a bare primitive; callers must add their own button chrome"]

**Verify:** `pytest tests/exact/path/to/test.py -v` green; [the spec
behaviour to check by hand]. If this task changes a rendered surface, the
last line is always: *open the affected screen in the running app and look
at it (screenshot).* This line is never folded away or delegated to a test.
````

## No Placeholders

Every task must contain what an engineer needs to act. These are **plan failures** — never write them:
- "TBD", "TODO", "implement later", "fill in details"
- "Add appropriate error handling" / "add validation" / "handle edge cases"
- "Similar to Task N" (state it again — the engineer may be reading tasks out of order)
- References to types, functions, or methods not defined in any task's Interfaces block

**Code belongs in a plan only where the choice is non-obvious and getting it wrong is expensive:** a schema, a migration, a cross-unit contract, a security constraint, an exact regex or limit from the spec. Never paste a component body, a test body, or a function the implementer will write anyway.

The replacement for a code block is the exact file, the exact signature, and the decision. `validate_branding_asset(kind, data) -> None, raises BrandingRefusal(code)` is a contract. Forty lines of its body is transcription.

## Self-Review

After you write the plan, run three checks yourself. This is not a review stage and not a user gate. Fix what you find inline and continue.

1. **Spec coverage:** every requirement in the analysis maps to a task. Add a task for a gap.
2. **Interfaces:** every name, signature and type that a task consumes matches what an earlier task produces. `clearLayers()` in Task 3 and `clearFullLayers()` in Task 7 is a bug.
3. **Budget:** count the plan's lines against the Plan Budget. Cut when the plan is over it.

## Plan Review

Review happens on code, once. A plan gets a review only when it draws a shape that is expensive to reverse after implementation starts: **if no task's Decisions block introduces a DB schema or migration, a public API or payload shape, or a cross-unit contract, skip the plan review entirely** and go to Execution Handoff.

When one of those is present: one reviewer, one pass, narrow scope. Use the judgment tier per cf-powers:choosing-subagent-models. Dispatch a single general-purpose subagent with [plan-document-reviewer-prompt.md](plan-document-reviewer-prompt.md), giving it the plan path and the analysis path — never your session history.

The only findings it may return are ones **expensive or irreversible to discover later**:
- a DB schema or migration shape other units will build on
- a public API, payload or cross-unit contract shape
- an ordering that would leave the tree red, or a dependency the index has backwards
- two units that write the same files
- a spec requirement silently dropped from every task

Everything else — whether a test will pass, whether markup renders, naming, wording — the implementer finds out in one command and code review catches for free. A plan reviewer reasoning about it is guessing.

**One iteration.** Fix what came back; do not re-dispatch. If the reviewer returns more than ~3 must-fix items, the plan is too detailed, not too thin — cut it rather than grow it.

**Security review** (cf-powers:review-as-security) only where a trust boundary is drawn for the first time: a new endpoint's authz, a new upload path, a new external input. Not because the feature "touches data". No performance review of a document — performance is measured on code.

## Anti-patterns

**Reviewing the document instead of the code.** One branch ran three reviewers over its plans for up to three rounds each. The result: whole commits whose only content was edits to plan files; a destructive "reset all branding" button nobody had asked for, proposed as a review finding and inserted into a plan; and explicit approval of `<TerraButton style={{ color: "var(--danger)" }}>` on a primitive whose docstring says callers must supply their own look — which shipped as an unstyled scrap of red text a human found the next morning. A reviewer reading a document cannot see a rendered screen. It spent its budget where it was blind and approved what it could not check.

## Execution Handoff

After you save all plan files and complete any applicable plan review, link
the saved plan (or index) and summarize the decisions the user needs to see.
Preserve any execution method and phase order the user already supplied.
If execution is already authorized, continue with those choices; do not ask
for the same authorization again. If the user requested only a plan, deliver
it and wait for an execution request. Ask only for a missing choice that
matters to the handoff.

**For multi-phase plans when the starting phase has not been chosen:**

Use dependency order if it determines the starting phase. Ask the following only
when multiple orders have materially different outcomes and context does not settle them:

**"Plans complete. Please review the [index](docs/plans/<filename>-plan-index.md). Which phase should we start with?"**

A multi-phase index runs through cf-powers:orchestrator, whichever executor each phase uses.

**When no execution method has already been supplied:**

Keep a prior choice. If implementation is authorized and no material tradeoff
needs the user, select the suitable executor, state why, and continue.
Use the following menu only when the choice needs the user's input:

**"Plan saved: [plan](docs/plans/<filename>.md). Two execution options:**

- **Subagent-driven** - a fresh subagent implements each task and a fresh reviewer checks it before the next task starts, then one whole-branch review. Most thorough. Costs a fresh context per task and per review.
- **Inline (Native)** - I implement every task myself in this session, then one fresh judgment-tier reviewer checks the whole branch. Cheapest and fastest. No independent review until the end. A mid-tier session model is enough, because the plan carries the decisions.

**For this plan I recommend <one of the two>, because <one sentence from the plan: how much the tasks depend on each other's interfaces, how many tasks there are, what a shipped mistake costs>. Which approach?"**

**If Subagent-driven chosen:**
- **REQUIRED SUB-SKILL:** Use cf-powers:subagent-driven-development

**If Inline chosen, or the host has no subagent tool:**
- **REQUIRED SUB-SKILL:** Use cf-powers:executing-plans
