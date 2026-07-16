"""Route this project's OWN inference through your ZAI GLM Coding Plan.

The two-environment split in one sentence: the smarter intelligence (Claude,
via Claude Code) BUILDS the project; the high-token-headroom plan (ZAI/GLM)
RUNS it. Agent loops are token furnaces — pointing one at your Anthropic
subscription burns through it fast, while the flat-fee GLM plan is sized for
exactly that volume.

Usage (at the top of any script that calls a model):

    from lab_common.secrets import load_secrets
    from lab_common.zai import configure_zai_inference
    load_secrets()
    configure_zai_inference()
    # anthropic / claude-agent-sdk calls now route to ZAI/GLM

Then use the "opus"/"sonnet"/"haiku" tier ALIASES in your code and let the
pinned map resolve them — never hard-code a raw glm-* id.
"""

from __future__ import annotations

import os

ZAI_ANTHROPIC_BASE_URL = "https://api.z.ai/api/anthropic"

# Tier -> GLM map. Overridable from .env (ZAI_*_MODEL).
# Ask by ALIAS (opus/sonnet/haiku) and let this resolve it — a raw glm-* id
# can stick as your global default and break your next claude-real session.
ZAI_MODEL_MAP = {
    "ANTHROPIC_DEFAULT_OPUS_MODEL": "glm-5.2",
    "ANTHROPIC_DEFAULT_SONNET_MODEL": "glm-5-turbo",
    "ANTHROPIC_DEFAULT_HAIKU_MODEL": "glm-4.7",
}


def configure_zai_inference(*, pin_models: bool = True) -> None:
    """Make Anthropic-SDK / claude-agent-sdk calls run on ZAI/GLM.

    Call AFTER load_secrets() (which supplies ZAI_API_KEY). Idempotent.
    """
    token = os.getenv("ZAI_API_KEY") or os.getenv("ANTHROPIC_AUTH_TOKEN")
    if not token:
        raise RuntimeError("No ZAI key — set ZAI_API_KEY in .env and call load_secrets() first.")
    os.environ["ANTHROPIC_AUTH_TOKEN"] = token
    os.environ["ANTHROPIC_BASE_URL"] = os.getenv("ZAI_BASE_URL", ZAI_ANTHROPIC_BASE_URL)
    # The SDK prefers x-api-key when ANTHROPIC_API_KEY is set; drop it so the
    # bearer token above is what authenticates against z.ai.
    os.environ.pop("ANTHROPIC_API_KEY", None)
    if pin_models:
        for alias, default in ZAI_MODEL_MAP.items():
            env_override = "ZAI_" + alias.removeprefix("ANTHROPIC_DEFAULT_")  # e.g. ZAI_OPUS_MODEL
            os.environ[alias] = os.getenv(env_override, default)


def zai_inference_summary() -> dict:
    """Non-secret view of the active routing, for diagnostics."""
    return {
        "base_url": os.getenv("ANTHROPIC_BASE_URL", "<unset>"),
        "opus": os.getenv("ANTHROPIC_DEFAULT_OPUS_MODEL", "<unset>"),
        "sonnet": os.getenv("ANTHROPIC_DEFAULT_SONNET_MODEL", "<unset>"),
        "haiku": os.getenv("ANTHROPIC_DEFAULT_HAIKU_MODEL", "<unset>"),
        "auth_token_present": bool(os.getenv("ANTHROPIC_AUTH_TOKEN")),
        "api_key_present": bool(os.getenv("ANTHROPIC_API_KEY")),
    }
