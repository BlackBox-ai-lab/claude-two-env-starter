"""Verify this project's wiring: .env secrets + ZAI/GLM inference routing.

    uv run python check.py          # show routing (no network)
    uv run python check.py --call   # also make one tiny live GLM request

Delete this file once your project doesn't need it — it's just a wiring proof.
"""

import os
import sys

from lab_common.secrets import load_secrets
from lab_common.zai import configure_zai_inference, zai_inference_summary


def _is_placeholder(key: str | None) -> bool:
    """True if the key is still the .env.example stand-in.

    new-project.sh seeds .env FROM .env.example, so a brand-new project always
    has a non-empty ZAI_API_KEY. Reporting that as "present" tells a first-time
    user they're wired when they aren't — and then --call fails with ZAI's
    "token expired or incorrect", which reads like THEIR key is broken rather
    than never pasted. Catch it here instead.
    """
    return not key or "xxxx" in key.lower() or key.strip() == "zai_token_"


def main() -> None:
    found = load_secrets()
    print(f".env found = {found}")

    # Bail BEFORE configure_zai_inference() — with no key it raises, and a raw
    # traceback is exactly what someone who just cloned this does not need.
    key = os.getenv("ZAI_API_KEY")
    if _is_placeholder(key):
        print("ZAI_API_KEY = not set yet\n")
        print("Next step: open .env and paste your key after ZAI_API_KEY=")
        print("  Get one at https://z.ai/manage-apikey/apikey-list")
        print("  (needs a GLM Coding Plan: https://z.ai/subscribe)")
        print("\nThen run this again:  uv run python check.py --call")
        sys.exit(1)

    # Confirm the key is reachable WITHOUT printing its value.
    print("ZAI_API_KEY = present")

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
    try:
        resp = client.messages.create(
            model=model,
            max_tokens=16,
            messages=[{"role": "user", "content": "Reply with exactly: ZAI OK"}],
        )
    except anthropic.AuthenticationError as exc:
        # A 30-line SDK traceback is a hostile first-run experience. Say the one
        # thing that's actually actionable.
        print(f"\nZAI rejected the key ({exc.status_code}). Check that:\n"
              "  - ZAI_API_KEY in .env is your real GLM Coding Plan key\n"
              "  - the plan is active at https://z.ai/subscribe", file=sys.stderr)
        sys.exit(1)
    except anthropic.APIStatusError as exc:
        print(f"\nZAI returned {exc.status_code} for model {model!r}.\n"
              "  If you changed the model id, switch by ALIAS (opus/sonnet/haiku),\n"
              "  never a raw id — see the README's tier map.", file=sys.stderr)
        sys.exit(1)
    text = "".join(b.text for b in resp.content if getattr(b, "type", None) == "text")
    print(f"\nlive {model} reply: {text.strip()!r}")


if __name__ == "__main__":
    main()
