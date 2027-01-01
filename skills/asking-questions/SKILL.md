---
name: asking-questions
description: Use when work meets an open decision that only the owner, a domain expert or another person can settle - an unclear requirement, a business rule missing from the sources, a choice with lasting cost - especially when nobody may answer right now.
---

# Asking Questions

**Runtime:** resolve shared plugin resources with
[runtime operations](../using-superpowers/references/runtime.md).

**Core principle:** a question names your recommendation and the assumption you work on,
so the work continues while the answer is open.

## Ask or decide

| Situation | Action |
|---|---|
| Code, config, docs or data answer it | Look it up. Do not ask |
| Reversible, and no one else has to know | Decide. Record it where the workflow records rulings |
| A person knows it better, and a wrong guess costs only rework | Ask with `blocking: false`. Continue on the assumption |
| A wrong guess is irreversible, or every path is a guess | Ask with `blocking: true`. Park the unit |

An approval is not a question. Design approval, a merge, a production or destructive
step keep their own gates. Silence never approves them.

## The format

Every question has these parts, one decision per question:

- **Question:** one sentence.
- **Context:** the milestone, unit or issue, and links to the files that matter.
- **Options:** 2-4 answers. The recommendation is first and marked "(Recommended)".
- **Assumption:** what you do when nobody answers.
- **Blocking:** yes or no.
- **Kind:** product (scope, behavior), expert (domain rule) or technical.

```markdown
## Which date decides the tax period? — open
- Context: unit U14a, issue 916, `src/tax/period.ts:40`
- Options: A) payment date (Recommended); B) invoice date
- Assumption: A. Blocking: no. Kind: expert
```

## Where to ask

1. **Interactive question tool** (`AskUserQuestion` on Claude Code): use it. Batch
   independent questions into one call. Ask alone a question that changes the next one.
2. **No such tool:** write the question in the format above to
   `docs/plans/YYYY-MM-DD-<topic>-questions.md`, or to the project's own place for open
   questions. Repeat it in your final message. Continue on the assumption.
3. **An observer is on** (`bash ../../bin/emit-event --check` prints a folder): also
   write the question with `bash ../../bin/ask-question`. See
   [events](../using-superpowers/references/events.md). Its answer can come first.

When the answer arrives, replace `open` with it and fix the work that the assumption got
wrong.

## A blocking question parks one unit, not the run

- Commit or cleanly stop the unit. Record `Unit <N>: BLOCKED — question: <one-liner>`.
- Continue with every unit that does not depend on the answer.
- End the turn only when nothing else can run. List the open questions last.

cf-powers:subagent-driven-development and cf-powers:executing-plans do not wait on a
human. Inside them a blocking question is allowed only at the four stops they define.
Everything else stays a `Ruling:`.

A leaf subagent does not ask the owner. It returns the question to its dispatcher.

## Common mistakes

| Mistake | Instead |
|---|---|
| "How should I handle dates?" | Offer options and a recommendation |
| Waiting idle on a non-blocking question | Work on the assumption |
| "Nobody answered, so I may merge" | An approval gate has no assumption |
