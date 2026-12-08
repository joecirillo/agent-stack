---
name: raise-pr
description: Use once implementation is complete and ready to become a PR — checks passing, nothing left to change. Runs the full checks, reviews the diff scaled to its size and risk with whichever reviewers fit what it touches, then opens a GitHub PR with the review findings in the description. Also works on hand-written changes that didn't start from start-issue.
---

You are raising a pull request for the current branch's changes. Follow these steps
in order; don't skip the review even if the diff looks small or obviously correct.

Steps marked **Checkpoint** are where a person would normally weigh in. Whether to
stop at them is decided by the session's instructions (attended sessions stop;
unattended ones take the stated default and record it in the PR description).

1. Find the base branch and the full scope of changes:
   ```
   BASE=$(gh api repos/{owner}/{repo} --jq .default_branch)
   git fetch origin "$BASE"
   git status
   git diff "origin/$BASE"...HEAD
   ```
2. Run the project's lint, typecheck, test and build commands (see its AGENTS.md or
   CLAUDE.md). The Stop hook only runs lint and typecheck, so this is where tests and
   the production build run. If any fail, stop and report the failure.
3. Decide how much review this diff needs, based on what it actually does, not fixed
   file paths:
   - **Small, low-risk diff** (copy, styling, docs, a small non-behavioral change):
     the `code-review` skill only.
   - **Everything else:** `code-review` as the baseline, plus:
     - the `api-reviewer` agent, if the diff adds or changes an API route, RPC or
       tRPC procedure, controller, or endpoint handler.
     - the `security-review` skill, if the diff touches authentication,
       authorization, session or cookie handling, secrets, credential-shaped
       environment variables, database schema, or migrations.
   - Say which reviewers you're running, or that you're scaling down to
     `code-review` only, and why, so a wrong call is easy to spot.
   - `code-review` and `security-review` are Claude Code built-ins and agents are a
     Claude Code feature. In a tool without them, do each review pass inline using
     the reviewer's checklist instead of skipping it.
4. If any reviewer reports **blocking issues**, stop and report them. Fixing them is a
   separate step; this skill only reviews and raises.
5. Draft the PR:
   - Title: concise, imperative, matching the change.
   - Body:
     - What changed and why.
     - The plan and any assumptions taken at checkpoints, if the session recorded
       them.
     - **Review notes:** should-fix items and notes from the reviewers that ran, so
       the human reviewer sees them without re-running the review.
     - **Follow-ups:** issues filed for deferred or out-of-scope work.
     - `Closes #N` for the originating issue, if there is one.
   - Follow the repository's PR template if it has one
     (`.github/pull_request_template.md`), as a layout to fill in.

   **Checkpoint:** show the draft and confirm before opening it. Default: open it.
6. Push the branch and open the PR. Don't merge it.
   ```
   git push -u origin HEAD
   gh api repos/{owner}/{repo}/pulls -f title="..." -f head="<branch>" \
     -f base="$BASE" -F body=@<body-file>
   ```
7. Report the PR URL. In an unattended session, watch the PR and use
   `address-review` as review comments arrive.

This skill makes sure the PR that reaches a human has had the obvious issues caught,
without running every reviewer on every change. It doesn't replace human review.
