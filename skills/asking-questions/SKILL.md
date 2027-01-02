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
| A wrong guess has a lasting cost, or every path is a guess | Ask with `blocking: true`. Park the unit |

**An approval is not a question.** A destructive step, a security-sensitive step, a merge,
a publish, or a scope-brief or design approval goes to the person in the session only.
Never write it with `ask-question` or into a question file. Silence, an answer file or an
inbox command never approves it.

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

**First check who started the session.** When `bash ../../bin/emit-event --check` prints
`run: <slug>`, an observer started it. Your human partner watches the observer and is
not present in the session, until they write there that they answer there. Then:

- Write each question with `bash ../../bin/ask-question`
  ([events](../using-superpowers/references/events.md)), one decision per record. Do not
  use the interactive question tool: nobody sees its prompt, and the run stops.
- `blocking=false`: continue on the assumption. If you coordinate the run, read the inbox
  at each task or phase boundary, before you ask for an approval, and before you finish.
- `blocking=true`: park the unit and continue other work. When nothing else can run, emit
  `run.waiting for=question what=<label>` and end the turn.
- An approval never goes to the queue. Ask for it in the text of the session. When nothing
  else can run, emit `run.waiting for=owner` and end the turn. Use `for=owner` also when a
  blocking question is open at the same time; the final text lists both.
- At the end of a turn, list each open question with its id, one-line question and
  assumption. Include the non-blocking ones.
- Only the session that emitted `run.started` emits `run.waiting`.
- When `ask-question` prints no id, nothing was written. If stderr names an argument
  error, correct the arguments once. Otherwise put the question in the text of the session,
  not in the interactive question tool. A blocking one still parks its unit, and the wait
  is `run.waiting for=question`.

In every other session, and when the owner wrote in the session that they answer there:

1. **A person is present in the session and the host has an interactive question tool**
   (`AskUserQuestion` on Claude Code): use it. Batch independent questions into one call.
   Ask alone a question that changes the next one. The call waits for the person, so never
   use it in an unattended run.
2. **Nobody can answer now, or there is no such tool:** write the question and continue on
   the assumption. Repeat it in your final message. Write it in the format above to
   `docs/plans/YYYY-MM-DD-<topic>-questions.md`, or to the project's own place for open
   questions. When `bash ../../bin/emit-event --check` prints `fabriika: <folder>`, also
   write it with `bash ../../bin/ask-question`
   ([events](../using-superpowers/references/events.md)).

When the answer arrives, replace `open` with it and fix the work that the assumption got
wrong.

## A blocking question parks one unit, not the run

- Commit or cleanly stop the unit. Record `Unit <N>: BLOCKED — question: <one-liner>`.
- Continue with every unit that does not depend on the answer.
- End the turn only when nothing else can run. List the open questions last.

cf-powers:subagent-driven-development and cf-powers:executing-plans do not wait on a
human. Three of their four stops are approvals. Only the fourth, a plan where every path is
a guess, can be a blocking question. Everything else stays a `Ruling:`.

A leaf subagent does not ask the owner. It returns the question to its dispatcher.

## Common mistakes

| Mistake | Instead |
|---|---|
| "How should I handle dates?" | Offer options and a recommendation |
| Waiting idle on a non-blocking question | Work on the assumption |
| An interactive prompt in a session that an observer started | `ask-question` |
| "Nobody answered, so I may merge" | An approval gate has no assumption |
