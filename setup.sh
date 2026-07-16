#!/usr/bin/env bash
# One-command setup. Run this right after you clone:
#
#     ./setup.sh
#
# It makes your .env, walks you through authorizing Claude Code on your
# Anthropic plan, and writes the token in for you. The only thing you paste by
# hand is your ZAI key — and it asks you for that too.
#
# Safe to re-run: it never overwrites a value you already have.
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ENV_FILE="$ROOT/.env"

say()  { printf '%s\n' "$*"; }
ok()   { printf '  \033[32m✔\033[0m %s\n' "$*"; }
warn() { printf '  \033[33m!\033[0m %s\n' "$*"; }

# Write KEY=VALUE into .env without ever echoing VALUE to the terminal.
set_env_value() {
  ROOT="$ROOT" KEY="$1" VALUE="$2" python3 - <<'PY'
import os, pathlib, re
p = pathlib.Path(os.environ["ROOT"]) / ".env"
key, val = os.environ["KEY"], os.environ["VALUE"]
t = p.read_text()
line = f"{key}={val}"
if re.search(rf"^{re.escape(key)}=.*$", t, flags=re.M):
    t = re.sub(rf"^{re.escape(key)}=.*$", line, t, flags=re.M)
else:
    t = t.rstrip("\n") + "\n" + line + "\n"
p.write_text(t)
PY
}

# Current value of KEY in .env ("" if unset/blank).
get_env_value() {
  [[ -r "$ENV_FILE" ]] || { printf ''; return; }
  sed -n "s/^$1=\(.*\)$/\1/p" "$ENV_FILE" | tail -1
}

say ""
say "Black Box — two-environment setup"
say "================================="

# ── 1. .env ──────────────────────────────────────────────────────────────────
if [[ -f "$ENV_FILE" ]]; then
  ok ".env already exists — keeping it"
else
  cp "$ROOT/.env.example" "$ENV_FILE"
  ok "created .env"
fi

# ── 2. Claude (Anthropic) — the BUILD side ───────────────────────────────────
say ""
say "1/2  Claude Code — your Anthropic plan (the 'build' side)"
if ! command -v claude >/dev/null 2>&1; then
  warn "Claude Code isn't installed. Get it: https://code.claude.com"
  warn "Then re-run ./setup.sh"
else
  if [[ -n "$(get_env_value CLAUDE_CODE_OAUTH_TOKEN)" ]]; then
    ok "Claude token already in .env — skipping"
  else
    say "     Interactive use only needs 'claude login'."
    say "     A token also lets it run headless (cron/CI). Set one up now?"
    read -r -p "     Authorize Claude Code and save the token? [Y/n] " reply || reply=""
    if [[ "${reply:-Y}" =~ ^([Yy]|)$ ]]; then
      say "     Opening your browser — approve, and I'll capture the token."
      # `claude setup-token` prints the token; grab it WITHOUT showing it.
      TOKEN="$(claude setup-token 2>/dev/null | grep -oE 'sk-ant-oat[0-9]+-[A-Za-z0-9_-]{20,}' | tail -1 || true)"
      if [[ -n "$TOKEN" ]]; then
        set_env_value CLAUDE_CODE_OAUTH_TOKEN "$TOKEN"
        ok "Claude token saved to .env (not printed anywhere)"
      else
        warn "No token captured — that's fine. 'claude login' covers interactive use."
        warn "To add one later:  claude setup-token   then paste it into .env"
      fi
    else
      ok "skipped — 'claude login' is all you need for interactive use"
    fi
  fi
fi

# ── 3. ZAI — the RUN side (the one that actually matters) ────────────────────
say ""
say "2/2  ZAI / GLM — the flat-fee plan your agents run on"
if [[ -n "$(get_env_value ZAI_API_KEY)" ]]; then
  ok "ZAI key already in .env — skipping"
else
  say "     Get one at https://z.ai/manage-apikey/apikey-list"
  say "     (needs a GLM Coding Plan: https://z.ai/subscribe)"
  read -r -s -p "     Paste your ZAI key (hidden, Enter to skip): " ZKEY || ZKEY=""
  say ""
  if [[ -n "$ZKEY" ]]; then
    set_env_value ZAI_API_KEY "$ZKEY"
    ok "ZAI key saved to .env"
  else
    warn "skipped — paste it into .env yourself: ZAI_API_KEY="
  fi
fi

# ── 4. Done ──────────────────────────────────────────────────────────────────
say ""
say "Done. Next:"
say ""
say "  source env.sh                      # gives you claude-real + claude-zai"
say "  ./new-project.sh ~/code/my-thing   # a project whose own inference runs on GLM"
say ""
say "Your keys are in .env, which is gitignored. They never leave this machine."
say ""
