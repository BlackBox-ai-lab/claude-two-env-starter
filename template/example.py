"""Mode 3 in ~20 lines: YOUR program's inference, running on GLM.

You built this project with Claude (claude-real / claude-zai — Mode 1/2).
When the program itself needs a model at runtime, it routes to your flat-fee
ZAI plan instead of burning your Anthropic subscription:

    uv run python example.py "summarize why the sky is blue in one line"
"""

import os
import sys

from lab_common.secrets import load_secrets
from lab_common.zai import configure_zai_inference

load_secrets()
configure_zai_inference()

import anthropic  # noqa: E402 — import after routing is configured

prompt = " ".join(sys.argv[1:]) or "Say hello in five words."
client = anthropic.Anthropic()
resp = client.messages.create(
    # The SDK needs a real model id — read it from the pinned tier map rather
    # than hard-coding a glm-* id (the map is the one place ids live).
    model=os.environ["ANTHROPIC_DEFAULT_OPUS_MODEL"],
    max_tokens=200,
    messages=[{"role": "user", "content": prompt}],
)
print("".join(b.text for b in resp.content if getattr(b, "type", None) == "text").strip())
