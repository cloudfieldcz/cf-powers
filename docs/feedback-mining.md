# Feedback mining

Maintainers use this procedure to improve the skills from real sessions. It finds
corrections that the user repeats to agents, and project rules that apply to more
than one project.

## 1. Extract

```bash
bin/mine-feedback
```

The script takes the project list from `~/.config/cf-powers/feedback-projects`.
That file is local to each maintainer and stays outside this repository. Write one
checkout path per line; `#` starts a comment. Paths given on the command line
replace the list.

The script reads `~/.claude/projects/<encoded path>/*.jsonl`. It keeps only the
messages that the user typed, each with the tail of the agent text before it. It
drops tool results, subagent transcripts, task notifications and system tags.

The output goes to `~/.cache/cf-powers/feedback/<project>-<timestamp>.txt`. The file
`last-run.json` in that folder records the last run per project. The next run reads
only newer messages. Use `--since 2026-12-01` to set the start date manually.

The output contains private conversation text. Keep it out of this repository.

## 2. Analyze

Dispatch one judgment-tier agent per project file, in parallel. Give each agent
this brief:

> Read the extract and the project's `CLAUDE.md`, `AGENTS.md` and
> `.claude/skills/*`. Skim the names and descriptions in `skills/` of cf-powers.
> Ignore plain task requests. Report:
> 1. Recurring correction patterns, each with 1–3 verbatim quotes (session id,
>    timestamp), frequency, and project-specific or generalizable.
> 2. Project rules that look generalizable, with the rule and file path.
> 3. For each generalizable item, the cf-powers skill it belongs to and whether
>    that skill already covers it.
> Do not edit files.

## 3. Decide and change

Merge the reports. A pattern qualifies when it appears in two or more projects, or
when the user repeated it in several sessions. Validate each claim against the
current skill text before you change a skill. Change skills with
`cf-powers:writing-skills`.
