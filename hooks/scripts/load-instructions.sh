#!/bin/bash
# SessionStart hook: print the global instructions so they reach the session's
# context. Plugins can't ship CLAUDE.md, and loading them here keeps them in
# step with the installed plugin version on every machine.
#
# The overlay depends on whether someone is watching, not on where the
# session runs: an attended cloud session should still ask first. Cloud
# sessions report CLAUDE_CODE_SESSION_ATTENDED; where it's absent, a cloud
# session is assumed unattended and a local one attended.
#
# With an overlay name as the only argument (as the `unattended` skill runs it),
# print just that overlay: the core instructions are already in the session.
set -euo pipefail

cat >/dev/null

ROOT="$(cd "$(dirname "$0")/../.." && pwd)"
INSTRUCTIONS="$ROOT/instructions"

is_attended() {
  if [ -n "${CLAUDE_CODE_SESSION_ATTENDED:-}" ]; then
    [ "$CLAUDE_CODE_SESSION_ATTENDED" = "1" ]
  else
    [ "${CLAUDE_CODE_REMOTE:-}" != "true" ]
  fi
}

if [ $# -gt 0 ]; then
  case "$1" in
    interactive | unattended) ;;
    *) echo "Unknown overlay: $1 (expected interactive or unattended)" >&2; exit 1 ;;
  esac
  echo "# Session rules switched to $1 (agent-stack plugin)"
  echo
  cat "$INSTRUCTIONS/$1.md"
  exit 0
fi

if is_attended; then
  OVERLAY="interactive.md"
else
  OVERLAY="unattended.md"
fi

echo "# Global instructions (agent-stack plugin, ${OVERLAY%.md} session)"
echo
cat "$INSTRUCTIONS/core.md"
echo
cat "$INSTRUCTIONS/$OVERLAY"
