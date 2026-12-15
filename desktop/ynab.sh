#!/bin/sh
# Starts the YNAB tool for the local AI (the same @maro-org/ynab-mcp the cloud Morning Refresh uses, pinned).
# The token comes from ~/.local-ai/mcp/ynab.env, filled once from 1Password (the "Token for YNAB MCP" field of the YNAB item in Private).
# Read-only unless ~/.local-ai/mcp/ynab-writes-on exists: the practice week runs read-only.
here="$HOME/.local-ai/mcp"
envfile="$here/ynab.env"
[ -f "$envfile" ] || { echo "ynab.sh: missing $envfile (fill it from 1Password, see the vault's Local AI page)" >&2; exit 1; }
export PATH="$HOME/.local-ai/node/bin:$PATH"
set -a; . "$envfile"; set +a
if [ -e "$here/ynab-writes-on" ]; then export YNAB_READ_ONLY=false; else export YNAB_READ_ONLY=true; fi
exec npx -y @maro-org/ynab-mcp@0.8.0
