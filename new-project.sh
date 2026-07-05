#!/usr/bin/env bash
# Scaffold a ready-to-code project from template/:
#
#   ./new-project.sh ~/code/my-agent-thing
#
# The new project BUILDS with Claude (claude-real / claude-zai) and RUNS its
# own inference on your ZAI/GLM plan (lab_common wiring, proven by check.py).
set -euo pipefail

TARGET="${1:?usage: ./new-project.sh <target-dir>}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

if [[ -e "$TARGET" && -n "$(ls -A "$TARGET" 2>/dev/null)" ]]; then
  echo "new-project.sh: $TARGET exists and is not empty — refusing to overwrite" >&2
  exit 1
fi

mkdir -p "$TARGET"
cp -r "$ROOT/template/." "$TARGET/"

# Name the project after its directory.
name="$(basename "$TARGET" | tr '[:upper:]_' '[:lower:]-')"
sed -i.bak "s/^name = \"my-two-env-project\"/name = \"$name\"/" "$TARGET/pyproject.toml" \
  && rm -f "$TARGET/pyproject.toml.bak"

cd "$TARGET"
git init -q
cp .env.example .env

if command -v uv >/dev/null 2>&1; then
  uv sync -q 2>/dev/null || uv venv -q
  echo "✔ venv ready (uv)"
else
  echo "! uv not found — install it (https://docs.astral.sh/uv/) or create a venv yourself"
fi

cat <<EOF

✔ $TARGET is ready.

Next:
  1. edit $TARGET/.env — paste your real ZAI_API_KEY (the .env stays local; it's gitignored)
  2. cd $TARGET && uv run python check.py --call     # proves the wiring end-to-end
  3. uv run python example.py "your first prompt"    # your program, GLM inference
  4. code with Claude on it: claude-real (quality) or claude-zai (volume)
EOF
