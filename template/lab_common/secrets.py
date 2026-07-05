"""Load this project's secrets from the repo-root .env — nothing else.

Call `load_secrets()` once at process start. It reads `.env` (plain dotenv,
no vault, no secrets manager) and injects the values onto `os.environ`
(your declared values win over whatever the parent shell inherited).

Self-check (never prints secret values):
    uv run python -m lab_common.secrets
"""

from __future__ import annotations

import logging
import os
from pathlib import Path

logger = logging.getLogger(__name__)

# Repo root = parent of this package dir.
_REPO_ROOT = Path(__file__).resolve().parents[1]
_ENV_PATH = _REPO_ROOT / ".env"

_BOOTSTRAPPED = False


def load_secrets(*, force_reload: bool = False) -> bool:
    """Load .env onto os.environ. Idempotent. Returns True if .env was found."""
    global _BOOTSTRAPPED
    if _BOOTSTRAPPED and not force_reload:
        return True

    if not _ENV_PATH.is_file():
        logger.warning("no .env at %s — cp .env.example .env and fill it in", _ENV_PATH)
        return False

    from dotenv import load_dotenv

    # override=True: the values you wrote in .env are what this project runs
    # on, even if the parent shell exported something else.
    load_dotenv(_ENV_PATH, override=True)
    _BOOTSTRAPPED = True
    return True


def _selfcheck() -> None:
    logging.basicConfig(level=logging.INFO)
    ok = load_secrets()
    print(f"dotenv_found={ok}")
    # Only confirm presence — never print values.
    sentinels = ["ZAI_API_KEY", "CLAUDE_CODE_OAUTH_TOKEN"]
    present = [k for k in sentinels if os.getenv(k)]
    print(f"present_sentinel_keys={present}")


if __name__ == "__main__":
    _selfcheck()
