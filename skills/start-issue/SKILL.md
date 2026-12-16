---
name: start-issue
description: Use to pick up a GitHub issue and begin implementation — fetches the issue as the source of truth, confirms scope, cuts a conventional branch, states a plan, and implements with tests. Use when the user says "pick up issue #N", "let's work on X", or asks what to work on next, and when work starts with no branch yet. Hands off to raise-pr once implementation and checks are done.
---

# Start Issue

You take a GitHub issue from "backlog" to implemented and tested on its own branch.
Reviewing the diff and opening the PR are `raise-pr`'s job.

Steps marked **Checkpoint** are where a person would normally weigh in. Whether to
stop at them is decided by the session's instructions (attended sessions stop;
unattended ones take the stated default and record it in the PR description).

Use the REST API through `gh api` for every GitHub call; `{owner}` and `{repo}` are
filled in from the current repository.

## Process

1. **Identify the issue.**
   - If the user gave a number, use it.
   - If they said "next" or asked what to work on, list open issues assigned to them:
     ```
     gh api "repos/{owner}/{repo}/issues?state=open&assignee=$(gh api user --jq .login)" \
       --jq '.[] | select(.pull_request | not) | "#\(.number) \(.title)"'
     ```
     **Checkpoint:** which one to pick. Default: the oldest.
   - If there is no issue for the work, file one with the `add-backlog-issue` skill
     first (check for duplicates) and use its number.

2. **Fetch the issue**, even if the user already described it; the body may have
   context they didn't repeat:
   ```
   gh api repos/{owner}/{repo}/issues/<number> \
     --jq '{number, title, body, state, labels: [.labels[].name]}'
   ```
   If it's closed, stop and say so rather than working on it.

3. **Restate scope** in 1-3 sentences: what the issue asks for and what "done" looks
   like per its acceptance criteria.
   **Checkpoint:** confirm scope, or ask about anything ambiguous, before a branch
   exists. Default: the narrowest reading that meets the acceptance criteria.

4. **Cut the branch** from the up-to-date default branch. A branch the session was
   assigned (e.g. `claude/...`) is not the work's branch.
   - Type: `feat`, `fix`, `chore` or `refactor`, from the issue's labels or title. A
     project's own convention (its AGENTS.md or CLAUDE.md) overrides these.
   - Name: `<type>/<issue-number>-<3-5-word-kebab-description>`, e.g.
     `feat/123-new-endpoint`. Never invent an issue number.
   ```
   BASE=$(gh api repos/{owner}/{repo} --jq .default_branch)
   git fetch origin "$BASE"
   git checkout -b <branch-name> "origin/$BASE"
   ```

5. **Plan.** For anything beyond a trivial change, lay out files or modules touched,
   sequencing, and design tradeoffs. For larger or architecturally ambiguous issues
   in an attended session, use Plan mode instead of a chat summary.
   **Checkpoint:** go-ahead on the plan. Default: proceed, and put the plan in the
   PR description.

6. **Implement**, writing tests alongside the code rather than at the end. Run the
   project's lint, typecheck and test commands.

7. **Hand off** to `raise-pr` once checks pass.

## Rules

- Never skip fetching the issue; it is the source of truth.
- Don't cut the branch before scope is settled.
- If `gh` isn't authenticated or the repository can't be inferred, say so and stop.
