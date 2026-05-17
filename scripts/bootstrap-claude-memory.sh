#!/usr/bin/env bash
# Install the project's curated .claude-memory/ contents into the
# Claude Code memory directory for this project on this host.
#
# Claude Code derives its per-project memory directory from the project
# path: /home/user/foo/bar -> ~/.claude/projects/-home-user-foo-bar/memory/
# This script auto-discovers the project path and mirrors .claude-memory/
# into the matching location. Run once per host, after `git clone`.
#
# Re-running overwrites the destination memory dir from the repo's
# .claude-memory/ — fine for a fresh bootstrap, but be aware that any
# local edits made directly in ~/.claude/projects/<slug>/memory/ will
# be replaced. Commit such edits back to the repo's .claude-memory/
# instead so they ship with the project.

set -euo pipefail

PROJECT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
SOURCE="$PROJECT_DIR/.claude-memory"

if [[ ! -d "$SOURCE" ]]; then
  echo "ERROR: $SOURCE not found." >&2
  echo "Run this from a clone of pincherx-100-runbook-lyrical-luth." >&2
  exit 1
fi

# Derive Claude Code's per-project memory dir slug: replace each '/' with '-'.
SLUG="$(echo "$PROJECT_DIR" | sed 's|/|-|g')"
DEST="$HOME/.claude/projects/$SLUG/memory"

mkdir -p "$DEST"
cp -r "$SOURCE/." "$DEST/"

COUNT="$(find "$DEST" -maxdepth 1 -type f -name '*.md' | wc -l)"

echo "Installed $COUNT memory files into:"
echo "  $DEST"
echo ""
echo "Project path: $PROJECT_DIR"
echo "Memory slug:  $SLUG"
echo ""
echo "Next: start Claude Code in this project directory."
echo "      Memory will load automatically."
