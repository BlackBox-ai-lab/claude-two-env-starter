#!/usr/bin/env bash
# Source this file to get two shell functions:
#
#   claude-real   -> Claude Code on your real Anthropic subscription (Pro/Max)
#   claude-zai    -> the SAME Claude Code CLI, inference routed to your
#                    ZAI GLM Coding Plan (flat fee, big token headroom)
#
#   source env.sh
#   claude-real  "refactor this module"
#   claude-zai   "run the boring batch job"
#
# Prefer not sourcing? bin/claude-real and bin/claude-zai are the same thing
# as standalone executables.
#
# This file only ever reads .env (plain dotenv). No vault, no secrets manager.
# If .env doesn't exist yet: cp .env.example .env and fill it in.

_two_env_root() {
  local src="${BASH_SOURCE[0]:-$0}"
  cd "$(dirname "$src")" >/dev/null 2>&1 && pwd
}

_two_env_load_dotenv() {
  local root
  root="$(_two_env_root)"
  if [[ ! -r "$root/.env" ]]; then
    echo "env.sh: no .env at $root/.env — cp .env.example .env and fill it in" >&2
    return 1
  fi
  set -a
  # shellcheck disable=SC1090
  source "$root/.env"
  set +a
}

# ── Mode 1: claude-real — your Anthropic subscription ─────────────────────
# Plain subscription auth. We deliberately UNSET custom-provider env vars
# first: per Anthropic's documented auth precedence, ANTHROPIC_AUTH_TOKEN and
# ANTHROPIC_API_KEY both OUTRANK your logged-in subscription — if a previous
# claude-zai call left them exported in this shell, `claude` would silently
# keep talking to z.ai even though you asked for the real thing.
# https://code.claude.com/docs/en/authentication.md#authentication-precedence
claude-real() {
  unset ANTHROPIC_API_KEY ANTHROPIC_AUTH_TOKEN ANTHROPIC_BASE_URL \
    ANTHROPIC_DEFAULT_OPUS_MODEL ANTHROPIC_DEFAULT_SONNET_MODEL ANTHROPIC_DEFAULT_HAIKU_MODEL

  # CLAUDE_CODE_OAUTH_TOKEN is only needed headless (CI, cron — no browser).
  # Interactive use just needs `claude login` once; .env is not required here.
  if [[ -z "${CLAUDE_CODE_OAUTH_TOKEN:-}" ]]; then
    local root
    root="$(_two_env_root)"
    if [[ -r "$root/.env" ]] && grep -q '^CLAUDE_CODE_OAUTH_TOKEN=' "$root/.env" 2>/dev/null; then
      set -a; source "$root/.env"; set +a
    fi
  fi

  claude "$@"
}

# ── Mode 2: claude-zai — same CLI, ZAI/GLM inference ──────────────────────
# Routes to z.ai's Anthropic-compatible endpoint and pins the tier map so the
# opus/sonnet/haiku ALIASES resolve to GLM models (always switch models via
# the aliases, never a raw glm-* id — a raw id can persist as your global
# default and then break a later claude-real session).
#
# ANTHROPIC_API_KEY (not just ANTHROPIC_AUTH_TOKEN) is exported ON PURPOSE:
# when you're also logged into a real Anthropic subscription, Claude Code's
# interactive startup preflights the selected model against YOUR Anthropic
# catalog — a GLM id isn't in it, so the session hard-blocks with "model may
# not exist" before any request is made. An API key makes Claude Code treat
# z.ai as a custom provider and skip that preflight. First launch asks
# "use custom API key?" once — answer yes.
claude-zai() {
  local root
  root="$(_two_env_root)"
  _two_env_load_dotenv || return 1

  if [[ -z "${ZAI_API_KEY:-}" ]]; then
    echo "claude-zai: ZAI_API_KEY not set in .env" >&2
    return 1
  fi

  export ANTHROPIC_BASE_URL="${ZAI_BASE_URL:-https://api.z.ai/api/anthropic}"
  export ANTHROPIC_DEFAULT_OPUS_MODEL="${ZAI_OPUS_MODEL:-glm-5.2}"
  export ANTHROPIC_DEFAULT_SONNET_MODEL="${ZAI_SONNET_MODEL:-glm-5-turbo}"
  export ANTHROPIC_DEFAULT_HAIKU_MODEL="${ZAI_HAIKU_MODEL:-glm-4.7}"
  export ANTHROPIC_API_KEY="$ZAI_API_KEY"
  unset ANTHROPIC_AUTH_TOKEN CLAUDE_CODE_OAUTH_TOKEN

  # Default to the `opus` alias (→ the GLM flagship) unless you passed --model.
  local -a model_default=()
  case " $* " in
    *" --model "*) ;;
    *) model_default=(--model opus) ;;
  esac

  claude "${model_default[@]}" "$@"
}
