#!/bin/sh
# Starts the YNAB tool for personal Claude's Morning Refresh in Switchboard (writes ON, so it can categorize).
# Separate from ynab.sh so the local AI's practice run stays read-only.
here="$HOME/.local-ai/mcp"
envfile="$here/ynab.env"
[ -f "$envfile" ] || { echo "ynab-claude.sh: missing $envfile" >&2; exit 1; }
export PATH="$HOME/.local-ai/node/bin:$PATH"
set -a; . "$envfile"; set +a
export YNAB_READ_ONLY=false
exec npx -y @maro-org/ynab-mcp@0.8.0
