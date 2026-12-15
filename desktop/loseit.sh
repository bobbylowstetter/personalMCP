#!/bin/sh
# Starts the Lose It tool (read-only use) for Personal Claude and the local AI.
# Login comes from ~/.local-ai/mcp/loseit.env. Values there can be plain or
# 1Password references (op://...), which 1Password fills in at start.
export PATH="/snap/bin:$HOME/.local/bin:$PATH"
here="$HOME/.local-ai/mcp"
envfile="$here/loseit.env"
launcher="$here/personalMCP/scripts/loseit-mcp.sh"
[ -f "$envfile" ] || { echo "loseit.sh: missing $envfile" >&2; exit 1; }
if grep -q 'op://' "$envfile"; then
  exec op run --no-masking --env-file "$envfile" -- sh "$launcher" serve
fi
set -a; . "$envfile"; set +a
exec sh "$launcher" serve
