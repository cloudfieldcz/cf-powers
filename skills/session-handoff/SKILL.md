---
name: session-handoff
description: Use when the user asks to hand off, stop and continue in a new session, or prepare a resume prompt; when context is running low in a long task; or when a long run must pause before the work is done.
---

# Session Handoff

## Overview

A fresh session must continue from files and git alone. The resume prompt is its only brief.

**Announce at start:** "I'm using the session-handoff skill to stop cleanly and write the resume prompt."

## 1. Stop at a coherent boundary

- Let in-flight writers finish and commit, or stop them cleanly.
- Leave nothing half-applied.
- Update the ledger, plan, or index status to match git.
- Commit uncommitted work with explicit paths, or list each uncommitted path and why.
- Write a handoff note next to the ledger when state does not fit in the prompt.

## 2. Move durable rules out of the chat

Rules that the owner stated in this session and that should outlive it go to project
instructions now. Follow the Collaboration Defaults in cf-powers:using-superpowers.
A rule only in the prompt dies with the next handoff.

## 3. Write the resume prompt

The final message ends with the resume prompt. It is the LAST element, in one fenced
block, ready to paste. Open and close it with four backticks, so code fences inside the
prompt do not close it. Write nothing after the block.

Write these parts, in this order:

1. **Workspace:** repository path and branch.
2. **Read first, in order:** ledger, plan or index, handoff note. Give absolute paths.
3. **Trust:** "Trust the ledger and git over memory. Check git status and log before acting."
4. **Binding rules, verbatim:** owner decisions, project rules stated in chat, the
   concurrency cap, and standing permissions. Name which steps may run without asking,
   for example push, dev deploy, or database reads. Copy the owner's words. Do not paraphrase.
   Do not forward a one-time production or destructive grant. The next session asks again.
5. **Current state:** one table with the columns Unit | State | Evidence. State is done,
   in progress, or waiting. Evidence is the age of the last commit or output, or the blocker.
6. **Next steps:** a numbered list. The first step is concrete and immediate.
7. **Reporting:** "Report status as this table. Do not ask between units. Batch owner
   questions and ask them together."

Above the block, give a short status for the user: what is done and what is left.

## Common Mistakes

| Mistake | Fix |
|---|---|
| Prompt in the middle of the message, followed by notes | Put the prompt last. Move notes above it. |
| Prompt relies on memory ("continue as discussed") | Name files, paths, and state. The next session knows nothing. |
| Rules or permissions paraphrased or left out | Copy the owner's words verbatim. Otherwise the next session asks again. |
| One-time production or destructive grant copied forward | Copy standing grants only. A one-time grant ends with this session. |
| Stop while a writer is mid-commit | Wait for the commit, or stop the writer and record the state. |
| Rules only in the prompt | Write durable rules to project instructions first. |
