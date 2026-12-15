#!/usr/bin/env bash
# Browser tool for the local AI: your real Google Chrome, in its own profile (separate from your everyday one).
# Runs from the vault so it can upload files like Career/Resume/Resume.pdf.
cd "$HOME/builds/personal/bobodocs" || exit 1
exec "$HOME/.local-ai/node/bin/node" "$HOME/.local-ai/mcp/node_modules/@playwright/mcp/cli.js" \
  --browser chrome \
  --user-data-dir "$HOME/.local-ai/browser-profile" \
  --output-dir "$HOME/.local-ai/browser-output" \
  --caps vision,pdf \
  --viewport-size 1400x900 \
  "$@"
