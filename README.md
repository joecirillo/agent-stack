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
| `add-backlog-issue` | File one standalone issue, after a duplicate check. Work needing several tickets becomes one parent issue with a `## Needs scoping` checklist, split later with `issue-scaffolder` |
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

An attended session (the CLI or the desktop app on your machine, or a cloud
session you're watching) stops at every checkpoint. The hooks fire at the
marked points:

```
session starts
 │  hook: core.md + interactive.md loaded
 │
you: "pick up #142"
 └─ start-issue
     ├─ fetches #142, restates scope ........ checkpoint: you confirm
     ├─ cuts feat/142-short-name from the default branch
     ├─ states the plan ...................... checkpoint: you say go
     └─ implements + tests
          after each response, if files changed:
          hook: lint + typecheck must pass
          on each commit: hook checks for secrets and the 50/72 format
 │
 └─ "Ready to raise the PR?" ................ checkpoint: you say yes
     raise-pr
     ├─ lint, typecheck, tests, build
     ├─ code-review (+ api-reviewer / security-review if the diff warrants it)
     ├─ shows the PR draft ................... checkpoint: you approve
     └─ pushes (hook: never to the default branch), opens the PR
 │
 … a reviewer comments …
you: "address the review on PR 57"
 └─ address-review
     ├─ triage: fix / reply / defer .......... checkpoint: you approve
     ├─ fixes, pushes, replies to each comment
     └─ deferred items → add-backlog-issue (shows you each draft)
 │
after merge: GitHub deletes the remote branch (see "After a PR merges")
```

An unattended session runs the same skills without stopping:

```
task: "work issue #142"
 │  hook: core.md + unattended.md loaded
 └─ start-issue (takes each checkpoint's default)
 └─ raise-pr once checks pass; defaults and plan go in the PR description
 └─ watches the PR
     … review comment arrives as an event …
 └─ address-review
```

At any point:

- **Out-of-scope work:** `add-backlog-issue` files it (asking first when attended).
  A feature that needs several tickets is filed as one parent issue; run the
  `issue-scaffolder` agent on it later to split it into sub-issues.
- **A suspected bug:** `/agent-stack:prove-it` produces one failing test as evidence.
- **A second opinion on a PR:** the `correctness-reviewer` or `adversarial-reviewer` agent.
- **Proof an endpoint works:** the `test-verifier` agent sends real requests to the dev server.

## Install on your machine

### Requirements

- `jq`, which the hooks use to read their input: `jq --version`
- The GitHub CLI, signed in with access to your repositories: `gh auth status`

### First install

Run from any folder. Both commands write to `~/.claude`, not to a project:

```bash
claude plugin marketplace add joecirillo/agent-stack
claude plugin install agent-stack@agent-stack
```

The plugin loads the global instructions itself. If your `~/.claude/CLAUDE.md`
still imports `instructions/core.md` or `interactive.md` from a checkout of this
repo, remove those lines once the plugin is installed, or the instructions load
twice. Keep anything else in that file.

### Updating

Installed copies only change when the plugin's `version` does. After a release
is merged:

```bash
claude plugin marketplace update agent-stack
claude plugin update agent-stack@agent-stack
```

Then restart open sessions: plugins load when a session starts. Projects that
keep their own copy of a skill or agent with the same name in `.claude/` may
still pick that copy; delete it once the plugin has it.

### Checking the instructions loaded

In a new interactive session, ask Claude to quote the line starting with
`# Global instructions (agent-stack plugin`. It should say `interactive
session`. A print-mode run should say `unattended session`:

```bash
claude -p "Quote the line starting with '# Global instructions (agent-stack plugin'"
```

### Running unattended on your machine

Either script it, which loads the unattended rules from the start:

```bash
claude -p "work issue #142"
```

or start an interactive session and switch it before you walk away:

```
/agent-stack:unattended work issue #142
```

A local session only runs while your machine is on. Tool permissions still
apply: a tool call that needs approval is refused in print mode and waits in an
interactive session. Allow the commands it needs in the project's
`.claude/settings.json`.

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
merge. Then, on your machine:

```bash
git checkout main && git pull
git fetch --prune
git branch -d feat/142-short-name
```

- `git pull` brings in the merged change.
- `git fetch --prune` removes your local records of branches GitHub has
  deleted (`origin/feat/142-short-name`). It doesn't touch your own branches.
- `git branch -d` deletes your copy of the merged branch. `git branch -vv`
  marks branches whose GitHub copy is gone as `[gone]`. If the PR was
  squash-merged, git can't see that the branch's commits landed and refuses;
  use `-D` once you've confirmed the PR merged.

Cloud sessions need none of this: their machine is discarded when the session
ends.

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
