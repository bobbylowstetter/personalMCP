# personal-mcp

The tools (MCP servers) that give Bobby's AIs his personal data, and the scripts that start them.

| Tool | Package | Access | Used for |
| --- | --- | --- | --- |
| `ynab` | [`@maro-org/ynab-mcp`](https://www.npmjs.com/package/@maro-org/ynab-mcp) 0.8.0 | read/write (Claude), read-only (local AI) | Morning Refresh: categorizing transactions |
| `loseit` | [`cabird/loseit-mcp`](https://github.com/cabird/loseit-mcp) (pinned by commit) | read-only | Weight history and food diary |
| `browser` | [`@playwright/mcp`](https://www.npmjs.com/package/@playwright/mcp) 0.0.86 | drives a separate Chrome profile | The local AI's web browsing |

No custom server code lives here, only launchers and config.

## How they're used now (desktop + Switchboard)

**Switchboard** (`~/builds/personal/switchboard`) is the one place that decides which AI gets which tool:
**Settings → Tools** on its page. It hands each tool to Claude when a chat or job starts, and writes the
local AI's ones into goose's settings. Edit the list there, not in `~/.claude.json` or goose's `config.yaml`.

The launchers it runs live in [`desktop/`](desktop/). The old paths are symlinks to them, so the list can keep
pointing at them:

| Launcher | Linked from | What it does |
| --- | --- | --- |
| `desktop/ynab-claude.sh` | `~/.local-ai/mcp/ynab-claude.sh` | YNAB for Personal Claude, writes on |
| `desktop/ynab.sh` | `~/.local-ai/mcp/ynab.sh` | YNAB for the local AI, read-only unless `~/.local-ai/mcp/ynab-writes-on` exists |
| `desktop/loseit.sh` | `~/.local-ai/mcp/loseit.sh` | Lose It, through `scripts/loseit-mcp.sh` below |
| `desktop/playwright-mcp.sh` | `~/.local-ai/bin/playwright-mcp.sh` | Chrome for the local AI |
| `desktop/package.json` | `~/.local-ai/mcp/package.json` | Pins the Playwright tool (installed in `~/.local-ai/mcp/node_modules`) |

**Secrets stay out of git.** The launchers read `~/.local-ai/mcp/ynab.env` and `~/.local-ai/mcp/loseit.env`
(plain values or 1Password `op://` references). Never put a token or password in this repo.

### Updating a tool

Updates are never automatic. Switchboard's **Check for updates** button (and its monthly
"Tool updates check" job) only reports what's newer. To update:

1. Read what changed (the Lose It tool gets your password: read the diff).
2. Change the pin here (`@0.8.0` in the YNAB launchers, the commit in `scripts/loseit-mcp.sh`,
   or `desktop/package.json` then `npm install` in `~/.local-ai/mcp`).
3. Press **Check** on the tool in Switchboard's Settings, then update its **Version** field there.

## Cloud Routines (paused)

The sections below describe the original cloud setup (`.mcp.json` + `.claude/settings.json`), used by Claude Code
on the web. Those routines are paused; the jobs now run in Switchboard. Notion is retired: reports go to the
bobodocs vault.

## Setup

### 1. Credentials (cloud)

`.mcp.json` (committed, safe) references `${YNAB_API_TOKEN}`, `${LOSEIT_EMAIL}`, and
`${LOSEIT_PASSWORD}` — Claude Code expands these from the environment at connect time.
It does **not** auto-load a `.env` file, so pick one:

- Copy `.env.example` to `.env`, fill it in, then before running Claude Code:
  ```bash
  set -a && source .env && set +a
  ```
- Or export them in your shell profile (`~/.zshrc`).
- For Cloud Routines / Claude Code on the web: add them as environment secrets on the
  environment the routine runs in.

`.env` is gitignored — only `.env.example` is tracked.

### 2. Verify the MCP servers connect

```bash
claude mcp list
```

You should see `ynab` and `loseit` connected.

## YNAB

### Why a PAT, not OAuth

Composio's shared YNAB OAuth app is capped at 25 authorized users and is often already
maxed out. For a single-user pipeline, a YNAB Personal Access Token sidesteps OAuth.

Generate one at YNAB → Account Settings → Developer Settings → New Token, and set it as
`YNAB_API_TOKEN`.

### Write access

`.mcp.json` sets `YNAB_READ_ONLY=false` so the routine can categorize transactions.
Writes are logged with undo entries (`list_undo_history` / `undo_operations`). Set it to
`"true"` to go back to read-only.

## Lose It!

Lose It! has no official API. `loseit-mcp` signs in with your account email/password and
calls the private web-app endpoint (GWT-RPC). That protocol is tied to Lose It!'s current
web build, identified by `LOSEIT_STRONG_NAME` / `LOSEIT_POLICY_HASH`, which change every
time Lose It! deploys.

- **Build IDs are discovered at startup.** `.mcp.json` launches `scripts/loseit-mcp.sh`,
  which runs `scripts/loseit_gwt_ids.py` to read the current IDs from Lose It!'s public
  web-app JS. If discovery fails it falls back to the IDs pinned in `.mcp.json` (refresh
  those by running the Python script by hand).
- **Type schemas are rebuilt at startup.** The lose-it SDK ships a fixed `_schemas.json`;
  when Lose It! changes a model class, every response containing it fails to decode
  ("response was too large to decode"). The launcher runs the server through
  `scripts/loseit_serve.py`, which rebuilds the schemas from the live JS whenever the build
  differs from the shipped one, caches them in `~/.cache/loseit-mcp/`, and falls back to
  the shipped schemas if the rebuild doesn't reproduce the unchanged types.
- **Pinned by commit.** The launcher runs `uvx` from a fixed commit (tag v0.6.0).
  This code receives your Lose It! password — skim the diff before bumping the pin.
- **Read-only by policy.** `.claude/settings.json` allows `get_weight_history`,
  `get_diary`, `search_food`, `describe_food`, `whoami`, `server_status`, and denies
  `log_food`, `log_custom_food`, `log_weight`, `delete_entry`.
- **Network.** In Claude Code on the web, the environment's network policy must allow
  `api.loseit.com`, `www.loseit.com`, and `d3hsih69yn4d89.cloudfront.net` (Lose It!'s
  web-app JS, used for build IDs and schemas), plus `github.com` / `pypi.org` for `uvx`
  to install the server.
- The session token is cached at `~/.config/loseit-mcp/session.json` and refreshes itself.

## Cloud Routines

Routines are project-scoped, so a Routine pointed at this repo picks up both MCP servers.
`permissions.defaultMode: dontAsk` plus the `PreToolUse` hook in `.claude/settings.json`
pre-approve the allowed tools so unattended runs don't stall on prompts.

The routine instructions live in the `bobodocs` Obsidian vault (private GitHub repo
`bobbylowstetter/bobodocs`), under `Personal AI/Jobs/`:

- **YNAB Instructions.md** → daily categorization and dashboard refresh.
- **Lose It Instructions.md** → weekly average weight + patterns (run on Mondays).

## Security note

Never commit a literal token or password into `.mcp.json` or anywhere else in this repo —
always go through `${VAR}` expansion and keep the real values in your environment, the
gitignored `.env`, or environment secrets.
