#!/bin/bash
# SessionStart hook: print the global instructions so they reach the session's
# context. Plugins can't ship CLAUDE.md, and loading them here keeps them in
# step with the installed plugin version on every machine.
#
# The overlay depends on whether someone is watching, not on where the
# session runs: an attended cloud session should still ask first. Cloud
# sessions report CLAUDE_CODE_SESSION_ATTENDED; where it's absent, a cloud
# session is assumed unattended and a local one attended.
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
