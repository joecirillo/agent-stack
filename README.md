# agent-stack

My Claude Code agent stack as a plugin: issue-driven workflow skills, review
agents, git guard hooks, and my global instructions. One install gives the same
stack on my machine and in Claude Code cloud sessions, so projects don't need to
commit any of it.

## What's in it

| Path | What |
| - | - |
| `skills/` | Issue → PR → review workflow skills |
| `agents/` | Review, verification and planning subagents |
| `hooks/` | Instruction loader, commit guard (secrets + 50/72), protect-main, quality gate, compaction recap |
| `instructions/core.md` | Global instructions for every session: code design, testing, git, quality bar |
| `instructions/interactive.md` | Overlay for attended sessions: about me, teaching, stop at checkpoints |
| `instructions/unattended.md` | Overlay for unattended sessions: proceed on defaults, record assumptions in the PR |
| `cloud/setup.sh` | Setup script for Claude Code cloud environments |
| `.claude-plugin/` | Plugin manifest and a marketplace listing this one plugin |

Plugin components are namespaced, e.g. `/agent-stack:start-issue`.

### Skills

| Skill | When |
| - | - |
| `start-issue` | Pick up an issue: fetch it, confirm scope, cut the branch, plan, implement with tests |
| `raise-pr` | Implementation done: full checks, review scaled to risk, open the PR |
| `address-review` | A PR has review comments: fix, reply, or defer each one |
| `add-backlog-issue` | File one standalone issue, after a duplicate check |
| `issue-updater` | Change existing issues, including blocking relationships |
| `prove-it` | Turn a suspected bug into one failing test (run it yourself; Claude won't start it) |
| `unattended` | Switch a session you started yourself to unattended rules before walking away, e.g. `/agent-stack:unattended work issue #142` (run it yourself) |

### Agents

| Agent | When |
| - | - |
| `api-reviewer` | An API route or schema changed; reviews against the project's AGENTS.md |
| `correctness-reviewer` | Independent read-only risk scan of a PR |
| `adversarial-reviewer` | Pressure-test 1-3 review findings |
| `test-verifier` | Prove an endpoint works by running the dev server and sending real requests |
| `issue-scaffolder` | Plan a body of work into a phased, dependency-linked backlog (attended sessions) |

## How sessions decide what to do

Two separate questions, each answered in one place:

1. **What can this machine do?** Skills use the GitHub REST API
   (`gh api repos/{owner}/{repo}/...`) for issues and PRs. It works locally and in
   cloud sessions, where `gh issue`, `gh pr` and GraphQL are blocked, so no skill
   needs a local/cloud branch.
2. **Is someone watching?** The `load-instructions` SessionStart hook prints
   `core.md` plus one overlay into the session's context: `interactive.md` when
   attended, `unattended.md` when not. It reads `CLAUDE_CODE_SESSION_ATTENDED`
   (set by cloud sessions); where that's absent, a cloud session
   (`CLAUDE_CODE_REMOTE=true`) counts as unattended and a local one as attended.
   An attended cloud session gets the attended overlay. To leave a session you
   started yourself running on its own, run `/agent-stack:unattended`, which
   loads the unattended overlay for the rest of the session. It doesn't change
   tool permissions: pick Auto in the cloud session's mode dropdown so tool
   calls don't wait for approval.

Skills mark the points where a person would normally weigh in as
**checkpoints**, each with a default. The attended overlay stops at them; the
unattended one takes the default and records it in the PR description.

Hooks enforce hard rules (no secrets in commits, no pushes to the default
branch). Instructions carry judgment calls.

### The workflow

Steps separated by a human pause are separate skills. In the same session they
share context, so nothing is passed between them.

```
Attended                                 Unattended
you: "pick up #142"                      task: "work issue #142"
 └─ start-issue (stops at checkpoints)    └─ start-issue (takes defaults)
you: "go"                                 └─ raise-pr, once checks pass
 └─ "Ready to raise the PR?"              └─ watches the PR
you: "yes"                                  … review comment arrives as an event …
 └─ raise-pr                              └─ address-review
  … review the next day …
you: "address the review on PR 57"
 └─ address-review
```

## Install on your machine

Run from any folder. Both commands write to `~/.claude`, not to a project:

```bash
claude plugin marketplace add joecirillo/agent-stack
claude plugin install agent-stack@agent-stack
```

The plugin loads the global instructions itself. If your `~/.claude/CLAUDE.md`
still imports `instructions/core.md` or `interactive.md` from a checkout of this
repo, remove those lines, or the instructions load twice.

## Install in cloud sessions

A cloud session only sees the cloned project repo, and it doesn't install
plugins that a project's `.claude/settings.json` enables. Install the plugin
with the environment's setup script instead:

1. On [claude.ai/code](https://claude.ai/code), edit the cloud environment.
2. Paste the contents of [`cloud/setup.sh`](cloud/setup.sh) into **Setup script** and save.

The script clones this repo and installs the plugin. It exits non-zero if any
step fails, which stops the session from starting, so a broken install is
visible instead of silently missing.

Cloud environments cache the setup result for about seven days. To pick up
changes to this repo sooner, edit and re-save the setup script, which forces a
rebuild.

## After a PR merges

There is no cleanup skill. Turn on **Automatically delete head branches** in
each repository's Settings → General so GitHub deletes the remote branch on
merge, then locally:

```bash
git checkout main && git pull && git fetch --prune
```

## Development

Load the working copy into one session without installing it:

```bash
claude --plugin-dir ~/dev/agent-stack
```

Validate before pushing:

```bash
claude plugin validate --strict .
```

The plugin's `version` in `.claude-plugin/plugin.json` controls updates:
installed copies only refresh when it changes, so bump it on each release.
