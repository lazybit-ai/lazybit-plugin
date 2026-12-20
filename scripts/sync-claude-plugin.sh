#!/bin/sh
# The Claude plugin lives in plugins/lazybit/ (the folder submitted to Anthropic's plugin directory, which
# accepts no symlinks and no AGENTS.md). Its skills are a copy of the root skills/, which Codex, Cursor,
# Gemini CLI and Antigravity read. Edit skills/ only, then run this script.
#   sh scripts/sync-claude-plugin.sh          copy skills/ into plugins/lazybit/skills/
#   sh scripts/sync-claude-plugin.sh --check  fail if the two differ (CI)
set -eu
cd "$(dirname "$0")/.."
if [ "${1:-}" = "--check" ]; then
  if diff -r skills plugins/lazybit/skills >/dev/null; then
    echo "plugins/lazybit/skills matches skills/"
  else
    diff -r skills plugins/lazybit/skills || true
    echo "plugins/lazybit/skills differs from skills/: run sh scripts/sync-claude-plugin.sh" >&2
    exit 1
  fi
else
  rsync -a --delete skills/ plugins/lazybit/skills/
  echo "copied skills/ to plugins/lazybit/skills/"
fi
