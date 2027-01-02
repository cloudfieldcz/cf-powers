# Changelog

All notable changes to cf-powers will be documented in this file.

Format follows [Keep a Changelog](https://keepachangelog.com/en/1.1.0/).
Project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

## [2.16.0] — 2027-01-02

### Changed
- A session that an observer started (`bin/emit-event --check` prints `run: <slug>`) writes
  its questions to the question queue with `bin/ask-question`. It does not use the
  interactive question tool, because the owner watches the observer and not the session.
  The owner can write in the session that they answer there. When `ask-question` prints no
  id, the question goes into the text of the session. `asking-questions`, `orchestrator`, `analysis` and the
  session-start note name the rule.
- When only blocking questions are left, such a session emits `run.waiting for=question`,
  lists the open questions and ends the turn. A turn that starts after a wait reads the
  inbox first. An observer must send the session a message to start that turn; the message
  grants nothing.
- Without an orchestrator, such a session reads the inbox at each task or phase boundary,
  before it asks for an approval, and before `run.finished`.
- An approval still never goes to the queue. The session asks for it in its text and emits
  `run.waiting for=owner`. This includes the approval of a scope brief and of a design.

Without an observer nothing changes. The contract version `v` stays 1.

### Added
- `test-driven-development`: a test is finite. A stream, a generator or a loop in a test
  ends by itself after a fixed count, also when the code under test is missing. A RED test
  fails by an assertion, not by a timeout or by memory. A RED test with an endless stream
  took all memory of a host and ended a run.

## [2.15.0] — 2027-01-02

### Added
- The result of each review goes on the pull request. `orchestrator` and the merge train of
  `finishing-a-development-branch` write one comment per review before the merge: reviewer
  role, reviewed head commit, the three counts and the blocking findings, or "none". An open
  security finding appears with its severity only. This holds with and without an observer.
  A project rule that forbids such comments wins.
- New event types `deploy.started` and `deploy.finished`, one pair per attempt, for a deploy
  that the project rules ask for after a merge.
- New event types `run.waiting` and `run.resumed`. An observer can now tell a run that waits
  for a person from a silent run. `heartbeat` stays the sign of an active wait, such as
  polling CI. `run.waiting` is a status: it requests nothing and grants nothing.

### Changed
- `review.verdict` is emitted when the review returns, before the merge command of the unit
  or train. The final review of a train has its own verdict, with `step=review` and
  `train=<name>`.
- `orchestrator` emits `run.finished` last, after a deploy and after every wait.

The new event types are additive. The contract version `v` stays 1.

## [2.14.0] — 2027-01-02

### Added
- Proportionate reviews. Each reviewer agent reports its blocking findings in full, and
  at most five smaller findings in one line each. Each report ends with a line that says
  what blocks the merge, or the approval of a document.
- A re-review has a fixed scope: the named findings and the regressions of their fixes.
  The reviewer template has a `{REVIEW_SCOPE}` placeholder for it. An issue in code that
  the fix did not touch is one line under "Outside the scope". A Critical issue, and an Important or HIGH issue of
  security or data loss, is reported in full and blocks the merge.
- `requesting-code-review` has a rule that stops the loop. Merge when no Critical and no
  Important issue is open. Minor issues go to an issue or a ledger, not to another round.
  After the second round without a Critical issue, no further round runs. Each open
  Important issue is then fixed and tested, shown to be wrong with evidence, or accepted
  by the owner. An issue of security or data loss, and each CRITICAL or HIGH finding of
  the security reviewer, is fixed or goes to the owner. CRITICAL and HIGH count as
  Critical and Important; MEDIUM and LOW count as Minor. The fix-loop rules of
  `subagent-driven-development`, `orchestrator` and `executing-plans` stay as they are.
- `bin/emit-event --check` prints `role: <role>` when `FABRIIKA_ROLE` holds a role word,
  and `role: invalid` for another value.
  The line stands before `run: <slug>`, which stays the last line.

### Changed
- `orchestrator` refreshes the base before the first unit: `git fetch origin`, a
  fast-forward of a clean base checkout, and every new branch from `origin/<base>`. It
  never resets, stashes or discards local work, and it does not move a branch that exists.
- `orchestrator` reads the role from the check. A session with another role than
  `orchestrator` emits neither `run.started` nor `run.finished`, and the run ledger holds
  the role of the session. A resume prompt names the role; the starter of the next
  session sets it in the environment.
- The contract folder is on only when `inbox/ack/` and `answers/ack/` are private folders
  too. `read-inbox` gives the reason for an ack folder that is a link or is open to others.
  2.13.0 refused the write without a message.
- A plan file name that holds only dots gives the default run `default`. 2.13.0 wrote no
  event for it.

## [2.13.0] — 2027-01-01

### Added
- A starter such as fabriika can name a run: it sets `FABRIIKA_RUN` for the session.
  `bin/emit-event --check` prints the slug as `run: <slug>`. Without `FABRIIKA_RUN`
  nothing changes.
- The Claude session-start hook emits nothing. It adds one fixed note when `FABRIIKA_RUN`
  is a valid run slug and the check confirms the contract folder. The note stands after
  the skill block and says that the name grants nothing.
- A named session without an orchestrator (one issue, a plan, an analysis) then emits
  `run.started` and `run.finished` itself, so an observer sees small runs too. On a host
  without hooks (Codex), a session that loads no emitting skill writes no `run.started`,
  unless the starter puts that instruction into its prompt.
- `FABRIIKA_ROLE` routes the inbox between several sessions of one run. `ask-question`
  writes the role into the question. `read-inbox` gives commands only to the role
  `orchestrator`, and gives an answer only to the role that asked. Without the variable
  nothing changes. A value that is not a role word gets nothing. The role is a routing
  label, not an access control.
- The session-start hook entry has a timeout of 15 seconds.

### Changed
- `orchestrator` uses the slug of the starter in its events when one is set. It writes
  the slug into the run ledger and into the resume prompt.
- One rule for a run slug in every script: `[A-Za-z0-9._-]`, no leading dot, at most 128
  characters. A call with another slug writes nothing. 2.12.0 had no length limit and
  accepted a leading dot. A plan file name that is the default run loses its leading
  dots, so such a plan still reports.
- The contract folder is on only when `questions/` and `runs/` are private folders too,
  as `inbox/` and `answers/` already were.

## [2.12.0] — 2027-01-01

### Added
- Optional observer contract: with a `.fabriika/` folder or `FABRIIKA_DIR`, runs report
  progress as plain files that a cockpit such as fabriika can read. Without it, the
  scripts do nothing. `docs/fabriika-contract.md` and its schemas define the format.
- The contract folder is used only when you own it, nobody else can write it, and git does
  not track it. Answers and commands never count as an approval.
- `bin/emit-event` appends one event, `bin/ask-question` writes an owner question, and
  `bin/read-inbox` prints and acknowledges answers and commands.
- `asking-questions` gives every question one format: options with the recommendation
  first, a working assumption, and blocking or not. A blocking question parks one unit,
  not the run.

### Changed
- `task-start`, `task-done` and `review-package` emit step events. Their output and exit
  codes are the same as before.
- `orchestrator`, `subagent-driven-development`, `executing-plans`,
  `dispatching-parallel-agents`, `analysis`, `writing-plans` and the merge train of
  `finishing-a-development-branch` emit events when the contract folder exists.
- The orchestrator reads answers and the commands `pause`, `resume`, `reorder` and
  `prompt` between units, when idle and on resume. An inbox item never grants a
  production or destructive step.

## [2.11.0] — 2026-12-15

### Added
- `session-handoff` stops a long task at a coherent boundary. It ends the final
  message with a paste-ready resume prompt in a fixed seven-part shape.
- `finishing-a-development-branch` defines a merge train: one integration branch,
  one CI run, and a merge only on fresh green CI over the current base.
- `analysis` adds a scope-validation brief (Core, Cut, Deferred, Owner decides, Cost)
  with five tests per proposed mechanism, in `scope-validation.md`.
- `verification-before-completion` adds a test-run policy: targeted tests per unit,
  one full suite at integration, and CI as the authoritative run.
- `bin/mine-feedback` extracts user corrections from Claude Code transcripts.
  `docs/feedback-mining.md` describes the repeatable review.

### Changed
- Collaboration Defaults: an earlier authorization covers the whole action chain.
  Progress questions get one status table. Owner rules go to project instructions.
- An authorized integration choice skips the finishing menu.
- Executor and implementer prompts run targeted tests, commit explicit paths, and
  never push, rebase or merge.
- The orchestrator reports status as one table with liveness evidence, honors the
  project concurrency cap, batches owner questions and merges through a train.
  An agent without output or commit for 30 minutes gets checked and re-dispatched.
- Parallel agents in a shared worktree do not commit. The dispatcher commits.
- Finishing cleanup deletes only merged branches and worktrees that the work created.
- A small confirmed defect in touched code gets fixed on the same branch. Larger
  items are deferred and listed in the final message.
- Tests that fail on main are not green. A CI rerun without evidence is not
  verification. External integrations need one call through the real client.
- Reviewers state likelihood and impact. They raise backward compatibility only when
  a deployed instance or persisted data exists, and skip by-design behavior.
- `documenting-changes` keeps hostnames and IPs out of repo docs and extends the
  canonical doc instead of a new section.
- `analysis` asks owner questions through the host question tool, recommendation
  first, and treats a reference system's behavior as the spec.

## [2.10.0] — 2026-10-15

### Changed
- `using-superpowers` adds Collaboration Defaults: provisional hypotheses, purposeful
  questions, clear recommendations, and criticism tied to behavior and impact.
- `analysis` replaces the mandatory 2-3 alternatives and the 200-300 word summary
  with real tradeoffs and decision-sized summaries. Language rules stay the same.
- Analysis records safe scope omissions and revisit conditions. Plans carry them
  forward only when the design omits something.
- Keep review requests tied to requirements, operating capability, and concrete risks.
- `verification-before-completion` adds an end-to-end check on representative data.

## [2.9.0] — 2026-10-09

### Changed
- `choosing-subagent-models` maps each tier to a Claude alias and a Codex model and
  effort in one table. The 16-row Codex task table becomes four tier rows.
- Claude routing uses the `haiku`, `sonnet` and `opus` aliases without version
  numbers. The host resolves each alias and enforces availability.
- Registered reviewer agents pin `model: opus` in their frontmatter instead of
  `inherit`. The host enforces judgment-tier reviews.
- The skill states that a lower tier is the purpose of routing. A red flag now
  catches plain inheritance from an Opus parent for executing-only work.
- Escalation is the same on both hosts: one tier up, or a narrower task at the top tier.

### Removed
- The repeated "Codex model selection" header in six skills and the "Codex table
  takes precedence" paragraph in three dispatching skills.
- Fable availability and Claude Code version checks in the Claude runtime reference.

## [2.8.0] — 2026-10-07

### Changed
- Clarify skill activation precedence: keep automatic workflows for complex or
  risky work and the direct path for known mechanical changes, with quality checks.
- Reuse approval for the same design, scope, and execution choice. Keep new material
  decisions and external actions behind their existing authorization boundaries.
- Apply documentation updates within the authorized change. Keep the five-layer
  inventory, include uncommitted files, and update the existing persistent guide.
- Load runtime references for host-specific operations and model guidance for
  dispatch or supported selection. Preserve model defaults and all reviewer tiers.
- Correct README descriptions of analysis routes, language, and cross-check roles.

### Fixed
- Follow-up to live Claude review: small production-code changes and refactors
  still load TDD before implementation. Size-based routing applies to design and
  planning, not work-method safeguards. Red Flags no longer suggest exploring
  before a work-method skill loads.
- Analysis handoff requires approval of the actual design, including material
  cross-check changes. Analysis artifacts and in-skill dialogue stay English;
  a global conversation-language preference does not change them.
- The basic trigger and explicit-request runners no longer pass on quoted tool text, process failure, timeout, or
  missing terminal results. Negative trigger expectations are supported.
  A missing trigger after an exhausted turn budget is a behavioral failure, not
  an infrastructure error. Isolated runners keep the active login on macOS and
  load no user settings, CLAUDE.md or MCP servers. Claude reference assertions
  are case-insensitive.

### Added
- Offline trace evaluator regressions and disposable config/documentation outcome fixtures.
- Concrete trigger repositories and isolated basic Claude runners. Summaries
  distinguish behavioral failures, infrastructure errors, and observed triggers
  whose turn budget ended before completion.


## [2.7.0] — 2026-10-07

Selective upstream sync, obra/superpowers v6.4.1 and v6.4.2. Details are in
[docs/upstream-sync.md](docs/upstream-sync.md).

### Added
- `executing-plans` is now a real inline execution mode. The session implements
  every task itself, with the same `.cf-powers/sdd/` workspace and ledger as
  `subagent-driven-development`, so the executor can change in the middle of a plan.
  The task's `Verify:` line is the gate for each task. One judgment-tier review of
  the whole branch runs at the end, followed by one fix pass. The old version
  stopped on every failed test and had no ledger or final review.
- New helper scripts `executing-plans/scripts/task-start` and `task-done`.
  `task-done` records a task as complete only when its verification command passes.
  New offline suite `tests/executing-plans-scripts`.
- Plans have a **Review Focus** section: at most five inputs or failure modes that
  the analysis implies but no test covers. Each one gets a test in the task that
  owns the code.
- `writing-plans` has a short self-review: analysis coverage, consistent Interfaces
  names, and the plan budget.
- Reviewers judge behavior the spec does not mention by what a reasonable user
  expects. A crash on an unnamed input is no longer Minor. Reviewers list the
  items they declined to judge, and the controller decides each one.
- Opt-in on Claude Code: one Sonnet subagent runs the whole SDD controller to save
  the session model's cost.

### Changed
- The `writing-plans` handoff offers subagent-driven and inline execution with
  their costs and recommends one for the plan. An execution method the user
  already chose is kept.
- TDD and the implementer prompt: the project's full test suite defines green.
  Report every failure by name, including failures you did not cause.
- Skills run bundled scripts through their interpreter (`bash …`, `node …`).
  Packagers such as the Codex marketplace can remove the executable bit.

### Fixed
- Two plans with the same file name in different directories no longer share one
  SDD workspace. Before, `task-brief` silently overwrote the other plan's brief.
- `review-package` rejects an empty range and a BASE that is not an ancestor of HEAD
  (exit 3).
- `requesting-code-review` uses `git merge-base origin/main HEAD` as the multi-commit
  base. Plain `origin/main` showed phantom deletions after main moved on.

## [2.6.1] — 2026-09-29

### Changed
- Claude routing names the models: Haiku for mechanical work, Sonnet 5.5 for
  implementation, Opus 5.5 for judgment and reviews. The `haiku` alias picks up a
  newer Haiku when it ships.
- Claude Fable 5.1 runs only on an explicit user request. The automatic Fable
  escalation for difficult tasks or repeated Opus failure is removed; repeated
  Opus failure now leads to a narrower task or a question to the user.
- Codex routing uses `gpt-6-sol` by default, including all reviews, and
  `gpt-6-luna` for mechanical work. `gpt-6-astra` is reserved for cross-system
  architecture, transaction/concurrency/permission decisions, difficult
  race/security test design, complex diagnosis, and repeated `gpt-6-sol`
  failure after task narrowing. Routine debugging starts on `gpt-6-sol`;
  an unknown root cause alone does not select Astra. `gpt-5.6-terra` is no longer used.

## [2.6.0] — 2026-09-25

### Added
- Technical text now follows the writing rules of Simplified Technical English
  (ASD-STE100): one statement per sentence, at most 25 words, active voice with a
  named actor, imperative for instructions, one term for one thing. The STE
  dictionary is not used. The rules cover comments, docstrings, commit messages,
  PR descriptions, analyses, plans, review reports and technical `docs/`. README,
  user guides and user-facing CHANGELOG entries are out of scope.
- New shared reference `skills/using-superpowers/references/technical-english.md`
  with the scope table and before/after examples. It lives under `skills/`, so
  standalone Codex installations reach it too.

### Changed
- `using-superpowers` carries a short Technical English section for the main
  session. The implementer and unit-executor prompt templates carry the full rule
  block for subagents, and their self-review checks it.
- `analysis`, `writing-plans`, `documenting-changes` and
  `finishing-a-development-branch` link the reference where they produce text.
- `code-reviewer` reports clear Technical English breaks in new comments and commit
  messages as Suggestions only.

## [2.5.3] — 2026-09-19

### Changed
- Code comments are now governed by one rule carried on every code-writing path:
  `using-superpowers` for the main session, and the implementer and unit-executor
  prompt templates for subagents, which skip that skill by design. A comment must
  say what the line cannot; roughly one comment line per ten lines of code is the
  smell threshold.
- `code-reviewer` no longer asks for comments and documentation to be present as a
  default. It reports over-commenting as a defect and requests a comment only where
  a reader would otherwise miss a non-obvious fact.

## [2.5.2] — 2026-09-19

### Fixed
- Scoped native Codex install/update identity checks to the temporary profile,
  so an existing global standalone installation does not cause false failures.

### Changed
- Added a Claude-only Fable 5.1 escalation for exceptionally difficult judgment
  tasks and repeated Opus failures after narrowing; normal Claude defaults and
  Codex routing remain unchanged.
- Centralized Codex workflow model and reasoning-effort defaults in
  `choosing-subagent-models`, with explicit loading from runtime and workflows.
  Preserved Claude model mapping and judgment-tier reviews, including rechecks.
- Clarified host availability checks, user overrides, bounded child context,
  escalation after repeated failure and limits on automatic effort increases.

## [2.5.1] — 2026-09-14

### Added
- Complete installation guide for Claude Code, Codex CLI and standalone IDE
  skills, including updates, removal, migration and troubleshooting.
- Standalone Codex skill installation for IDE environments through
  `bin/codex-skills install|uninstall`, using the complete checkout and native
  symlink discovery. Refuses unrelated destinations and preserves shared roles.
- Real App Server discovery and installer lifecycle test; VS Code UI execution
  remains unverified.

## [2.5.0] — 2026-09-14

### Added
- Native Codex plugin manifest and repo marketplace, sharing the cf-powers skill
  bodies and reviewer definitions with Claude.
- Runtime references for skill loading, model tiers, reviewer dispatch, worker
  continuation, bounded waits, available slots and detached worktree handoff.
- Read-only `bin/check-integrity`; Codex runs hookless like upstream v6.3.0.
- Offline integrity/manifest tests and an isolated real Codex install/update test
  using skills/list and hooks/list, plus reproducible behavior fixtures.

### Compatibility
- Preserved cf-powers workflow decisions. Model labels and tool invocations now
  resolve through the active runtime; all review tiers, skip flags, conditional
  plan review, SDD fix limits and orchestrator ledgers remain local policy.
- Codex CLI 0.154.0 native install/update/discovery and a clean-context review
  forward-test passed. Full workflow, desktop UI and new Claude behavior checks
  remain tracked in `docs/codex-verification.md`; previous Claude test results
  cover the upstream-sync baseline, not this port.

### Changed
- **`analysis` — preserve intent.** Adapted upstream dev `3b4f2ca`: distinguish
  requirements from assumptions in the existing design summary and carry the
  intended outcome into the analysis. Ask only for missing design-relevant
  information; no additional approval stage.
- **`writing-plans` — preserve the handoff choices.** Adapted upstream dev
  `069edf3`: link the saved plan and retain the user's execution method and
  phase order. Plan-only requests stop at delivery; already-authorized
  execution proceeds. Keeps v2.4.0's conditional plan review.
- **Upstream tracking.** Corrected the stale v6.2.0 sync reference and recorded
  the current main/dev audit. The subsequent Codex port adds dual-runtime support.

## [2.4.0] — 2026-09-02

Real-usage feedback release: a CRUD feature in a consuming project cost 117
commits, 7 716 plan lines for 2 370 code lines, and shipped an admin page whose
buttons had no chrome despite 4 234 test lines and five review rounds.

### Changed
- **`writing-plans` — plans record decisions, not the implementation.** New
  Plan Budget (at most a third of the expected production lines; a ~200-line
  unit gets a 30-60 line plan, with a stop rule), a decision-vs-transcription
  test for every line, a task template of Delivers / Files / Interfaces /
  Decisions / Trap / Verify in place of the five-step TDD enumeration, and a
  No Placeholders section that bans vagueness without demanding code. Units
  are vertical slices with a checkable split test: two units that touch the
  same files are one unit. Real-session evidence: a CRUD feature of 2 370
  production lines carried 7 716 lines of plans and 117 commits.
- **`writing-plans` — plan review is skipped unless a task's Decisions block
  draws a schema, public API/payload shape or cross-unit contract; then one
  reviewer, one pass, narrow scope.** Replaces the dev + security + perf loop
  of up to three rounds. The reviewer
  prompt now lists what it may not do (no new scope, no UI markup, no code, no
  style, nothing code review catches for free); security review only where a
  trust boundary is drawn for the first time; more than ~3 must-fix findings
  means cut the plan, not re-dispatch. The old loop produced plan-only
  commits, invented a destructive button, and approved the markup that
  shipped broken.
- **`verification-before-completion` — seeing is a verification command.**
  Two new Common Failures rows (UI change works / Feature is done) and a
  section naming the mechanism (`run` skill, Playwright screenshot). Every
  prior row was something a terminal prints.
- **`orchestrator/unit-executor-prompt`, `subagent-driven-development`
  implementer and task-reviewer prompts — rendered-surface evidence.** A unit
  or task that changes UI reports each screen opened (screenshot path or what
  was seen); the task reviewer treats a UI diff without it as Important and
  never approves markup as rendering correctly from the diff alone.
- **`requesting-code-review` — `{UI_EVIDENCE}` placeholder.** A diff that
  touches a rendered surface ships with a screenshot or an instruction to run
  the app; the reviewer template checks the rendered surface.
- **`orchestrator` — shared-file collisions are a merge signal**, not a
  batched question; tracked-index status cells are folded into the unit's
  last commit or batched per phase, never committed alone.
- **`test-driven-development/writing-good-tests` — "What a Test Costs".**
  Prefer the hand-written list over a derivation that needs a defending
  docstring; test a fact once, at one boundary.

## [2.3.0] — 2026-09-02

Selective upstream sync (obra/superpowers v6.2.0 → v6.3.0), Claude Code scope
only. Upstream added no new skills and no new agents in this range; the bulk of
its release was other harnesses (Devin CLI, Hermes Agent, Grok Build CLI, Codex,
Copilot), all skipped. Two upstream changes were deliberately not taken: the
`git worktree remove --force` guard in `finishing-a-development-branch` (we
removed worktree handling from that skill entirely, and SDD forbids creating
worktrees), and the ESM conversion of `render-graphs.js` (upstream can do it
because its `package.json` declares `"type": "module"`; this repo has no
`package.json`, so `import` would break the script under Node).

### Changed
- **`subagent-driven-development` — rulings replace stalls.** The controller no
  longer parks the run on a plan conflict, an ambiguity, or a plan defect: it
  decides, records `Ruling: <what> — <why> — <what it costs if wrong>` in the
  ledger, and keeps going. Exactly four things still stop it — an irreversible
  or destructive operation, a security-sensitive action, a side effect outside
  this repository (merge, push to a shared branch, publish), and a plan so
  broken every path forward is a guess. The breaker's load-bearing branch,
  the BLOCKED handler, the plan-mandated-finding branch, the final-review
  residuals and the process graph all follow. A donated upstream session had
  sat blocked almost nine hours on a question the controller could have
  decided itself.
- **`subagent-driven-development` — `Finish` rolls up every ruling.** Before the
  workspace is deleted, all `Ruling:` lines go into the final message under
  "Rulings I made", in order, each with its cost if wrong. Otherwise decisions
  taken on the human partner's behalf die with the workspace.
- **`subagent-driven-development` — the pre-dispatch conflict scan produces a
  table, not a verdict.** One row per task pair sharing a file or interface,
  one row per task for internal self-agreement, written to the ledger.
  "The scan is clean" without those rows is not a scan that was run.
- **`subagent-driven-development` — same-shape micro-tasks batch.** Several
  small independent edits of the same kind go out as ONE dispatch brief listing
  every file and its change, reviewed as one diff. Reserves one-dispatch-per-task
  for work needing its own judgement, tests, or review surface.
- **`subagent-driven-development` — bounded waits.** No short-timeout polling and
  no single open-ended wait: work locally while children run, and when genuinely
  idle wait in five-to-ten-minute stretches, reconciling live children between
  them so a stuck child is noticed in minutes.
- **`subagent-driven-development` — reads the plan's analysis at setup.**
  Conflicts inside a plan now resolve against the analysis document rather than
  being guessed at; a plan with no reachable analysis gets a ledger note, and
  rulings made without one are marked provisional.
- **No-subagent contract for workers and reviewers.** `implementer-prompt.md`,
  `task-reviewer-prompt.md`, `re-review-prompt.md`,
  `requesting-code-review/code-reviewer.md` and all five agents in `agents/`
  now state that they do the work themselves and never spawn subagents — above
  all never a reviewer. Upstream observed every worker-spawned reviewer
  duplicating the task review the controller dispatched anyway, a full extra
  review seat per task.
- **`task-reviewer-prompt.md` — illegible evidence is re-read, not re-run.** A
  truncated or unlocatable test report is re-read at its stated path and, if
  genuinely missing, reported as a gap; regenerating it by re-running the suite
  is not verification.
- **`task-reviewer-prompt.md` — batched dispatches are checked file by file.**
  Every file listed in the brief must have its hunk; a listed file the diff
  never touches is a Missing finding.
- **`writing-plans` — plans carry an `Analysis:` pointer.** The plan argues from
  the analysis, so the analysis travels with it, on single-phase plans too.
  Executors read both.
- **`analysis` — ceremony scales to the task.** A new classification gate at the
  front of the skill routes the request to one of three paths, announced out
  loud so the user can override: **spike** (feasibility question — present the
  probe in 2-3 sentences, investigate, report a recommendation, keep no code),
  **bounded** (a scoped change to a flow that already exists in this repo —
  clarifying questions, a short design in chat, then straight to
  implementation; no analysis document, no plan document), and
  **architectural** (Phases 1-8 in full). Adds a `HARD-GATE`: every path stops
  for explicit approval before implementation — what scales with simplicity is
  the artifact, never the approval. The one-way ratchet upgrades the path when
  hidden complexity appears and never downgrades. Adds a Red Flags table
  covering the seven ways an agent talks itself into a lighter path, and scopes
  "cross-check is mandatory" to the architectural path so it cannot be dodged by
  relabelling.

### Fixed
- **`writing-skills/render-graphs.js` works on Windows.** `execFileSync('dot',
  …)` replaces shelling out through `execSync`, and the availability probe runs
  `dot -V` instead of `which dot`, which is not a command on Windows. The
  CommonJS `require()` form is retained deliberately (see the note above).
- **`subagent-driven-development` process graph** — the load-bearing-finding
  branch now has an outgoing edge to the ledger-parking node. It was a dangling
  terminal, which contradicted the new "rule and continue" semantics. (Fix is
  ours; upstream left the node dangling.)

### Removed
- **The dead OpenCode/Codex surface.** `tests/opencode/` had failed since the
  repository's first commit: `setup.sh` copies
  `$REPO_ROOT/.opencode/plugins/superpowers.js`, and `.opencode/` has never
  existed here — `git log main -- .opencode` is empty. The fork imported the
  tests, `lib/skills-core.js` and the harness docs, but not the plugin they
  exercise, so the suite tested a component this repository does not ship.
  Nothing ship-side referenced any of it: `hooks/`, `bin/`, `commands/` and the
  plugin manifest never mentioned `skills-core`, and `lib/skills-core.js` was
  still on the pre-rename `superpowers:` namespace, having never been migrated
  with the rest of the repository. Removed `tests/opencode/` (6 scripts),
  `lib/skills-core.js` (emptying `lib/`), `docs/README.opencode.md` and
  `docs/README.codex.md` — both install guides pointing at `obra/superpowers`
  for harnesses this plugin does not target. The offline test sweep is now
  honestly green rather than green-with-two-known-failures. Upstream's original
  OpenCode design and implementation plans stay in `docs/plans/` as historical
  record.

### Security
- Regenerated `.claude-plugin/integrity.sha256` for the changed `SKILL.md`
  files.

## [2.2.0] — 2026-08-22

Two additions aimed at the same problem: one session doing everything itself
until it runs out of context, on the most expensive model available.

### Added
- **`skills/orchestrator/`** — a session-level orchestrator for jobs too big for
  one context window. It never does the work: it establishes a work list (a plan
  index, or one it scouts and writes itself), then per unit chooses between
  delegating the whole thing to an executor
  (`unit-executor-prompt.md`) and running
  `subagent-driven-development` on it, reviews every unit on Opus, runs a
  three-round fix loop, and records progress in a run ledger that survives
  compaction and makes a fresh-session resume free. Applies to plan indexes,
  migrations, bug batches, audits and doc passes alike.
- **`skills/orchestrator/scripts/orchestrator-workspace`** — run-scoped,
  git-ignored workspace (`.cf-powers/orchestrator/<slug>/`). Accepts the file a
  run is driven from or a bare slug for jobs with no file behind them; rejects
  path traversal.
- **`commands/orchestrate.md`** — `/orchestrate` invokes the skill.
- **`skills/choosing-subagent-models/`** — the model-tier rule for every
  dispatch: Haiku for completely mechanical work, Sonnet for work whose shape is
  already decided, Opus (the session default) for review of any kind and for
  anything with an open question. Deciding question: does the task require
  deciding anything, or only executing decisions already made?
- **`tests/orchestrator-scripts/run-test.sh`** — six scenarios over
  `orchestrator-workspace` in a throwaway git repo.

### Changed
- **`subagent-driven-development`** — Model Selection now defers to
  `choosing-subagent-models` and maps the tiers onto its roles in a table;
  reviewers (task, scoped re-review, final) are explicitly never downgraded,
  replacing the earlier "scale the reviewer to the diff" guidance. Routes
  multi-plan work to `orchestrator`.
- **Model guidance added to** `dispatching-parallel-agents`,
  `requesting-code-review`, `analysis` (its four cross-check reviewers inherit
  the session default rather than being scaled down) and the three SDD prompt
  templates.
- **`executing-plans`** — points multi-phase indexes at `orchestrator`.

## [2.1.0] — 2026-07-25

Selective sync from upstream [obra/superpowers](https://github.com/obra/superpowers)
v6.0.3 → v6.2.0 (70 commits, upstream releases v6.1.0, v6.1.1 and v6.2.0).
**No new skills or agents appeared upstream** — the `SKILL.md` set is
byte-identical between v6.0.3 and v6.2.0, and upstream still has no `agents/`
or `commands/` directories. Only the Claude-Code-relevant changes were adopted;
all Codex/Gemini/Pi/Antigravity/Cursor work and the vendor-neutral vocabulary
rewrite were deliberately skipped. See [docs/upstream-sync.md](docs/upstream-sync.md)
for the full record and rationale.

Note for anyone scripting against the SDD helpers directly: `review-package`
gained a leading `PLAN_FILE` argument and `sdd-workspace` now requires one.
The skill that drives them was updated in lockstep, so normal use is unaffected.

### Added
- **`skills/test-driven-development/writing-good-tests.md`** — replaces
  `testing-anti-patterns.md`. Rebuilt as a positive catalog and absorbs a
  falsifiability discipline: name the production change that would fail the
  test, derive expectations independently of the code under test, and close
  with a mutation check. Two traps are named with a hard stop in the gate
  function — the **string-presence trap** (grep-style assertions on scripts,
  skills and prompts counterfeit falsifiability; the observable is behaviour,
  never text) and the **change-detector trap** (a constant assertion can fail
  on every intentional edit and still protect nothing).
- **`skills/subagent-driven-development/re-review-prompt.md`** — scoped
  re-review template. Verdicts each prior finding ADDRESSED / NOT ADDRESSED,
  inspects only the fix diff, and routes out-of-scope observations to the
  ledger so they cannot extend the loop. Read-only, model required.
- **SDD five-round circuit breaker and controller adjudication** — park with a
  ruling, or STOP as `BLOCKED` when a finding is load-bearing. Every ruling is
  a ledger entry.
- **`tests/systematic-debugging/run-test.sh`** — four scenarios over
  `find-polluter.sh` in throwaway toy projects with a stubbed `npm`.
- **Rationalization tables** in `finishing-a-development-branch` (8 rows) and
  `requesting-code-review` (2 rows).

### Changed
- **SDD workspace is plan-scoped.** `sdd-workspace PLAN_FILE`
  resolves `.cf-powers/sdd/<plan-basename>/`; `review-package` takes
  `PLAN_FILE` as its first argument; the ledger names its plan on line 1; the
  workspace is deleted once the final review is clean. The flat directory had
  no plan identity and no end-of-life, so a follow-up plan in the same working
  tree could read the previous plan's ledger as its own progress — upstream
  observed this in the wild, and measured 6–13 tool calls of cross-plan git
  forensics per resume even when controllers correctly refused the stale
  ledger. The `.gitignore` moves up to `.cf-powers/sdd/`, covering every plan.
- **SDD fix loop resumes the implementer.** A round is one fix dispatch plus
  one scoped re-review. Rounds 1-3 resume the original implementer via
  `SendMessage` (context intact); rounds 4-5 dispatch fresh on a more capable
  model. `SKILL.md` is reorganized by lifecycle. Previously the loop had no
  termination condition at all.
- **`finishing-a-development-branch` no longer offers to discard your work.**
  The skill runs when the work is finished and green, so "Discard this work"
  next to "Merge" advertised destroying it. Discard survives as an
  explicit-request-only path with the same typed-`discard` ritual. Also:
  confirm the base branch before merging, and stop on a failing merged result.
- **`using-superpowers` bootstrap compressed**, 116 → 73 lines and 5583 → 4132
  bytes (−26%). It is injected into every session, so its size is a recurring
  cost. The graphviz flowchart encoded exactly two sentences as nine nodes and
  eight edges and is now those sentences; Instruction Priority folded into
  User Instructions. Both flag tables survive untouched, including our
  fork-specific Skip Flags table.
- **Compression sweep across 9 skills** — recaps, benefits-selling prose, and
  metrics this fork never measured are gone. Load-bearing arguments were
  relocated, not deleted: TDD's "Why Order Matters" rebuttals became
  Common Rationalizations rows because upstream measured outright deletion
  degrading test-first behaviour under pressure (8/10 → 5/10, on both Claude
  and Codex), and `systematic-debugging`'s verification pointer moved into
  Phase 4 Step 3 where the agent stands when it needs it.
- **`hooks/hooks.json` declares `"shell": "bash"`** on the SessionStart hook.
  The Windows docs' canonical `hooks.json` example was also realigned with the
  shipped file — it still showed `session-start.cmd` and a `resume` matcher.

### Fixed
- **`find-polluter.sh` finds test files again.** `find .` emits `./`-prefixed
  paths, so the pattern in the script's own usage line (`src/**/*.test.ts`)
  matched nothing — and `wc -l` over empty input then reported
  `Found 1 test files`, so the script claimed to be working while running zero
  tests. Also matches `**/` collapsed, so a test directly under the base
  directory is no longer silently skipped. (upstream #2008, #2011)
- **The Windows SessionStart hook loads the bootstrap again.** The command
  string starts with a quoted path, which broke both shells Claude Code may
  hand it: PowerShell parsed the quoted string as an expression and died on
  the next bareword, and cmd.exe's `/c` quote rule dropped the outer quotes
  when the path contained a metacharacter, truncating at a `(` in a profile
  path. Either way the bootstrap silently never loaded. Claude Code ≥ 2.1.81
  resolves `shell: "bash"` to Git for Windows; older versions ignore the key.
  (upstream #1751, #1918)

### Removed
- `skills/test-driven-development/testing-anti-patterns.md` (superseded).
- `spec-reviewer`-era trailing note in `task-reviewer-prompt.md`; the fix loop
  owns that behaviour now.
- Recap and social-proof sections: `The Bottom Line` from
  `receiving-code-review`, `writing-skills` and `verification-before-completion`;
  `Real-World Impact` and `Key Benefits` from `dispatching-parallel-agents`;
  `Why This Matters` from `verification-before-completion`; `Real-World Impact`
  from `systematic-debugging` and from three reference files
  (`condition-based-waiting.md`, `root-cause-tracing.md`,
  `testing-skills-with-subagents.md`); `Remember` from `writing-plans`, which
  also removes its instruction to use `@` syntax — a contradiction with
  `writing-skills`, which warns `@` force-loads the file on every load.
- `Integration` listings from `requesting-code-review`, `executing-plans`,
  `finishing-a-development-branch` and `subagent-driven-development`. Every
  named skill already appears at its point of use.

### Testing
Offline suites green: `tests/sdd-scripts/run-test.sh`,
`tests/systematic-debugging/run-test.sh`, `tests/integrity/run-test.sh`.

Real-session suites were run against this working tree for the first time:
`tests/skill-triggering/` **6/6**, `tests/explicit-skill-requests/` **4/4**,
`tests/claude-code/` SDD skill suite **9/9** (454s).
Running them required fixing the harnesses first — see the
`fix(tests)` commit. Every one of these suites had been broken in a way that
reported success: `--output-format stream-json` now requires `--verbose`, so
no session had been starting at all, and `if … | tee` returned tee's status,
so a run where all six tests failed printed "Passed: 6". The `claude-code`
suite was also querying the installed plugin rather than the working tree.

Four assertions in `tests/claude-code/test-subagent-driven-development.sh`
described the pre-v2.0.0 design (spec-review-before-quality ordering, pasted
task text instead of the `task-brief` file handoff) and were updated to the
current one.

## [2.0.0] — 2026-06-29

Selective sync from upstream [obra/superpowers](https://github.com/obra/superpowers)
v5.1.0 → v6.0.3 (our last sync was v5.0.7). No new skills or agents appeared
upstream in that range. Only the Claude-Code-relevant changes were adopted;
the multi-harness work and vendor-neutral vocabulary rewrite were deliberately
skipped. See [docs/upstream-sync.md](docs/upstream-sync.md) for the full record
and rationale.

The headline is the **subagent-driven-development rewrite** — a breaking change
for anyone dispatching the old reviewer prompt files (hence the major bump).

### Changed
- **`subagent-driven-development` rewritten** (upstream v6.0.0 + the v6.0.3
  Claude Code fix), adapted to this fork:
  - One reviewer per task with two verdicts (spec compliance + code quality)
    via a single new `task-reviewer-prompt.md`, replacing the separate
    `spec-reviewer-prompt.md` and `code-quality-reviewer-prompt.md` (both
    removed — **breaking** if you dispatched them directly).
  - A single broad whole-branch review at the end (reuses
    `requesting-code-review`'s `code-reviewer.md`) instead of re-reviewing
    every task.
  - File-based handoff: new `scripts/task-brief`, `scripts/review-package`,
    and `scripts/sdd-workspace` write task text, review diffs, and a progress
    ledger to a self-ignoring `.cf-powers/sdd/` directory in the working tree
    — not under `.git/`, which Claude Code denies agent writes to. (We use
    `.cf-powers/sdd/`, not upstream's `.superpowers/sdd/`.)
  - Every dispatch must name its model explicitly (an omitted model silently
    inherits the session's most expensive one); a pre-flight plan review; the
    controller may no longer tell a reviewer what to ignore or pre-rate
    severity; reviewers are read-only; a durable progress ledger lets a
    compacted controller resume instead of re-running finished tasks.
  - `implementer-prompt.md` now reads a task brief, writes a detailed report
    to a file, returns a <15-line summary, and carries TDD red/green evidence.
  - Kept the Claude Code dialect (`Task tool (general-purpose)`) and our
    `docs/plans/` layout; dropped the upstream `using-git-worktrees`
    integration line (we manage branches ourselves).
- `tests/sdd-scripts/run-test.sh` added — covers `sdd-workspace`,
  `task-brief` (incl. the code-fence guard), and `review-package`
  (multi-commit range) in throwaway git repos.

### Fixed
- `systematic-debugging`: the redirection bullet read `"Ultrathink this"`, the
  exact keyword Claude Code scans for — it silently switched every session that
  loaded the skill into extended thinking. A hyphen (`"Ultra-think this"`)
  breaks the keyword while keeping the text readable. (upstream #1283)
- `writing-skills`: the Discovery Workflow list skipped step 2; restored
  "Searches skills". Replaced two `@`-prefixed file links with plain references
  (the skill's own guidance warns `@` force-loads files and burns context).
  Fixed the duplicate `### 4.` heading (Cross-Referencing is now `### 5.`).

### Added
- `writing-skills`: **Match the Form to the Failure** — a table for picking the
  right kind of guidance (prohibition vs. positive recipe vs. structural slot vs.
  conditional) based on the baseline failure type, with a scope note on the
  Bulletproofing section. **Micro-Test Wording Before Full Scenarios** — a cheap
  per-wording verification step (no-guidance control, 5+ reps, manual reads)
  before committing to full pressure scenarios. Two matching checklist items.
- `writing-plans`: **Task Right-Sizing** guidance, a **Global Constraints** block
  in the plan header template (project-wide rules copied verbatim), and a
  per-task **Interfaces** block (consumes/produces contracts for implementers who
  see only their own task).

## [1.8.0] — 2026-05-18

### Added
- SHA-256 integrity baseline for every `skills/*/SKILL.md` file
  (`.claude-plugin/integrity.sha256`).
- `bin/update-integrity` helper that regenerates the baseline by
  discovering every `skills/<name>/SKILL.md` and hashing it.
- `tests/integrity/run-test.sh` covering positive, tampered, and
  missing-baseline paths.
- `SECURITY.md` describing the supported versions, reporting channel,
  scope, and threat model.

### Changed
- `hooks/session-start` now verifies the integrity baseline before
  injecting `using-superpowers/SKILL.md` into the session context. On any
  failure (missing baseline, mismatched hash, no hash utility) the hook
  emits a `<security-alert>` block instead of injecting unverified skill
  content (fail-closed).
- Release procedure documented in [README.md](README.md#releasing): the
  baseline must be regenerated before bumping the version.

## [1.7.0] — 2026-05-17

Last release before the integrity baseline work. See git history for
prior changes.
