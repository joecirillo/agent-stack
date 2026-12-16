---
name: add-backlog-issue
description: Use to file a single standalone GitHub issue as a backlog item — a bug you noticed, a small idea, a "someday" task, or out-of-scope work found mid-task. No phase structure or dependency mapping; work that needs several tickets is filed as one parent issue to scope later. Checks for duplicates, drafts title/body/labels, then creates it. For scoping a full body of work into a phased backlog with dependencies, use the issue-scaffolder agent instead; for changing an issue that already exists, use the issue-updater skill instead.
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

   **If the item needs several tickets** (one feature with separate pieces of
   work), still file a single issue: the parent. Splitting work into tickets is a
   planning decision for the `issue-scaffolder` agent, not this skill.
   - Title: the feature (`Add photo import`), not one of its parts.
   - Body: what the feature is and why, then a `## Needs scoping` section with a
     checklist of the parts you can see, each one line:
     ```
     ## Needs scoping
     - [ ] Store uploaded photos in R2
     - [ ] Extract recipe fields from a photo
     - [ ] Preview screen before saving
     ```
     The list is a starting point for scoping, not a commitment to that split.
   - Labels: add `needs-scoping` if the repository has it.

   **Checkpoint:** show the draft for edits. Default: file it as drafted.

4. **Create it:**
   ```
   gh api repos/{owner}/{repo}/issues -f title="..." -F body=@<body-file> \
     -f 'labels[]=<label>'
   ```

5. **Report** the issue's number and URL.

## Rules

- Never create sub-issues, dependencies or phases. Multi-ticket work becomes one
  parent issue with a `## Needs scoping` checklist; say in the report that it
  needs splitting with the issue-scaffolder agent.
- Don't modify existing issues; point to the issue-updater skill.
- Never create labels as part of this skill. If a wanted label doesn't exist, leave
  it off and say so.
- If `gh` isn't authenticated or the repository can't be inferred, say so and stop.
