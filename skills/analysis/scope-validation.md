# Scope Validation

A roadmap, spec, or earlier analysis is a proposal, not a requirement. A sentence
that says what a mechanism achieves is a hypothesis. Test it before you fund it.

The output is a one-page brief that the owner approves before deeper analysis.

## When

- Run it on the architectural path, before Phase 2.
- Run it when the source text names mechanisms, threat models, guarantees, or SLAs.
- Run it when the source says a technique is "the only way" to get a result.
- Skip it for spikes and bounded changes. For a bounded change, apply the five tests
  inline to each mechanism that the short design adds.
- Skip it when the user specified the change exactly, or the bug has a known cause.

## The brief

Write these seven parts, in this order. Write in English, as the analysis does.

1. **User value** — 1–3 sentences in a user's words. No mechanisms, no table names.
2. **Done when** — observable from outside the system. "Implemented" and "tested" do not count.
3. **Core** — the minimum that delivers part 1. A short list.
4. **Cut** — what you drop. Give a one-line reason for each.
5. **Deferred** — real, but not now. Give the trigger that revives each one.
6. **Owner decides** — only where paths really diverge. Quote the source sentence that forces the choice.
7. **Cost** — a rough number of units or dispatches, and one concrete reduction the owner can take.

Cap the brief at one page, about 60 lines. If it does not fit, the item is too big.
Split it and brief one half.

Parts 4 and 5 are mandatory. A brief that cuts nothing was not read critically.

## Five tests per mechanism

Apply the tests to each mechanism that the source proposes, not to the item as a whole.

| Test | Question | On fail |
|---|---|---|
| **Who asked?** | Name the person or the requirement. "The document says so" is not an answer. The document can quote its own earlier analysis. If a compliance or audit requirement names the mechanism, keep it in Core or move it to Owner decides. Never cut it on your own judgment. | Cut, or Owner decides |
| **Name the adversary** | For a security or integrity mechanism, name the adversary or failure concretely. Ask whom the mechanism actually binds. If the adversary already has database access, or is the administrator the mechanism records, stop. | Cut |
| **Claim test** | A benefit stated as fact ("the only thing that makes X detectable") is a hypothesis. Check it cheaply now. | Owner decides, with the claim quoted verbatim |
| **Cascade test** | Name each element that this mechanism forces into existence. Elements that spawn elements consume the budget. | Cut, or Owner decides |
| **Ship-without test** | Ship the feature without the mechanism. Does any user notice? | Cut |

Each element lands in exactly one of parts 3–6. The part is its verdict. Do not leave
a proposed element unmentioned.

Cut on your own judgment. Keep part 6 for real forks. A brief where everything is
"Owner decides" is a quiz, not a decision.

## Approval gate

Ask the "Owner decides" items and the brief approval through the host's question tool,
batched, with your recommendation as the first option. See the analysis skill's
question rules.

In a session that an observer started, split them:

- The "Owner decides" items are questions. Write each one to the question queue with
  `blocking=true` (cf-powers:asking-questions).
- The brief approval is an approval. Ask for it in the text of the session and emit
  `run.waiting for=owner`, never with `ask-question`. An answer file never approves the
  brief. Ask after the answers are in the brief; a later answer that changes the brief
  needs a new approval.

Do not start Phase 2, cf-powers:writing-plans, or cf-powers:orchestrator
before the owner answers and approves the brief. That answer is the spec. The source document is not.

Brief approval is not design approval. The analysis HARD-GATE still applies.

## Link to the analysis document

- Each Cut and Deferred item becomes an entry in the document's "Scope decisions"
  section. The one-line reason becomes the safety rationale. The Deferred trigger
  becomes the revisit condition.
- Core becomes the scope of "Proposed solution".
- Done-when feeds the "Testing" section.
- Do not write the brief a second time inside the document.

## Red flags

| Thought | Reality |
|---|---|
| "The roadmap says we need it" | Quote a person or a requirement. A document can quote its own earlier guess. |
| "Nothing to cut here" | A brief with no Cut section was not read critically. |
| "The threat model is the DBA editing rows" | That adversary already has the database. The mechanism does not bind them. |
| "I'm on page three" | Split the item and brief one half. |
| "The document sounded certain, so it goes in Core" | Certainty in the source is a claim. Run the claim test. |
| "I'll start the analysis while the owner reads the brief" | The owner's answer is the spec. Wait for it. |
