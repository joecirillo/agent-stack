---
name: unattended
description: Switch the rest of this session to unattended rules — proceed on checkpoint defaults, record assumptions in the PR, raise the PR without asking. Use when the user starts a session and won't be watching it.
disable-model-invocation: true
argument-hint: "[task to run unattended]"
allowed-tools: Bash(${CLAUDE_PLUGIN_ROOT}/hooks/scripts/load-instructions.sh:*)
---

The user won't be watching the rest of this session. From now on, follow these rules
instead of the attended rules loaded at session start. Where the two conflict, these
win; everything in the core instructions still applies.

!`"${CLAUDE_PLUGIN_ROOT}/hooks/scripts/load-instructions.sh" unattended </dev/null`

Tool permissions aren't changed by this skill. If a tool call needs approval, it
will still wait; say so in the PR description if work was blocked by it.

Task: $ARGUMENTS
