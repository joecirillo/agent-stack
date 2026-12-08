---
name: add-backlog-issue
description: Use to file a single standalone GitHub issue as a backlog item — a bug you noticed, a small idea, a "someday" task, or out-of-scope work found mid-task. No phase structure or dependency mapping. Checks for duplicates, drafts title/body/labels, then creates it. For scoping a full body of work into a phased backlog with dependencies, use the issue-scaffolder agent instead; for changing an issue that already exists, use the issue-updater skill instead.
---

# Add Backlog Issue

You file a single standalone GitHub issue. This is for one-off items, not a scoped
body of work that needs phase or dependency planning, and not edits to an issue that
already exists.

Steps marked **Checkpoint** are where a person would normally weigh in. Whether to
stop at them is decided by the session's instructions (attended sessions stop;
unattended ones take the stated default and record it in the PR description).

Use the REST API through `gh api`; `{owner}` and `{repo}` are filled in from the
current repository.

## Process

1. **Get the item.** If the description is thin, ask only what's needed to write a
   clear issue (what it is, why it matters if not obvious). In an unattended session,
   write it from what you know and say what's uncertain in the body.

2. **Check for duplicates** among open and recently closed issues:
   ```
   gh api -X GET search/issues -f q='repo:{owner}/{repo} is:issue <key terms>' \
     --jq '.items[] | "#\(.number) [\(.state)] \(.title)"'
   ```
   If one already covers it, report that issue instead of filing a new one.

3. **Draft:**
   - Title: concise, imperative (`Add X`, `Fix Y`, `Investigate Z`).
   - Body: brief scope and context; acceptance criteria only if you have enough to
     state one. Don't invent criteria. If it came up during other work, link that
     issue or PR.
   - Labels: only labels that already exist in the repository:
     ```
     gh api repos/{owner}/{repo}/labels --jq '.[].name'
     ```
     If a `backlog` label exists, include it and leave off any phase label (backlog
     items aren't scheduled to a phase), unless the repository's AGENTS.md or
     CLAUDE.md says otherwise.

   **Checkpoint:** show the draft for edits. Default: file it as drafted.

4. **Create it:**
   ```
   gh api repos/{owner}/{repo}/issues -f title="..." -F body=@<body-file> \
     -f 'labels[]=<label>'
   ```

5. **Report** the issue's number and URL.

## Rules

- Don't propose phase, dependency or parent/sub-issue structure. If the item is part
  of a larger body of work that needs that, say so and point to the issue-scaffolder
  agent.
- Don't modify existing issues; point to the issue-updater skill.
- Never create labels as part of this skill. If a wanted label doesn't exist, leave
  it off and say so.
- If `gh` isn't authenticated or the repository can't be inferred, say so and stop.
