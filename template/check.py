"""Verify this project's wiring: .env secrets + ZAI/GLM inference routing.

    uv run python check.py          # show routing (no network)
    uv run python check.py --call   # also make one tiny live GLM request

Delete this file once your project doesn't need it — it's just a wiring proof.
"""

import os
import sys

from lab_common.secrets import load_secrets
from lab_common.zai import configure_zai_inference, zai_inference_summary


def main() -> None:
    found = load_secrets()
    print(f".env found = {found}")
    # Confirm the key is reachable WITHOUT printing its value.
    print(f"ZAI_API_KEY present = {bool(os.getenv('ZAI_API_KEY'))}")

    configure_zai_inference()
    print("\nZAI inference routing:")
    for k, v in zai_inference_summary().items():
        print(f"  {k:20} = {v}")

    if "--call" not in sys.argv:
        print("\n(pass --call to make one tiny live GLM request)")
        return

    # Minimal end-to-end proof: one ~8-token GLM completion via the ZAI endpoint.
    import anthropic

    model = os.getenv("ANTHROPIC_DEFAULT_OPUS_MODEL", "glm-5.2")
    client = anthropic.Anthropic()  # reads ANTHROPIC_BASE_URL + ANTHROPIC_AUTH_TOKEN
    resp = client.messages.create(
        model=model,
        max_tokens=16,
        messages=[{"role": "user", "content": "Reply with exactly: ZAI OK"}],
    )
    text = "".join(b.text for b in resp.content if getattr(b, "type", None) == "text")
    print(f"\nlive {model} reply: {text.strip()!r}")


if __name__ == "__main__":
    main()
