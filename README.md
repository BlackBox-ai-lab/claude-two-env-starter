# claude-two-env-starter

**One `.env`. Two inference providers. Three modes.** The turnkey version of
the two-environment setup: the smarter intelligence — Claude — **builds** your
projects, and the high-token-headroom plan — ZAI/GLM — **runs** them.

Why split it at all? Because running agents is a token furnace. An agent loop
generates tokens all day and all night, and pointing that at your Anthropic
subscription — even a Max plan — burns it out fast. A flat-fee GLM Coding Plan
is sized for exactly that volume. So you keep both, and you reach for the
right one on purpose:

| Mode | Command | What runs where |
|---|---|---|
| 1 | `claude-real` | Claude Code on your **Anthropic subscription** — the quality lane, for building |
| 2 | `claude-zai` | The **same** Claude Code CLI, inference on your **ZAI/GLM plan** — **free Claude coding**: vibe code forever on the flat fee |
| 3 | `./new-project.sh` | A ready-to-code project whose **own runtime inference** routes to GLM |

No vault, no secrets manager, no cleverness. Everything reads one gitignored
`.env`.

## Install (about 60 seconds)

```bash
git clone <this-repo> && cd claude-two-env-starter
cp .env.example .env        # paste your ZAI key (one value)
source env.sh               # gives you claude-real + claude-zai
```

Prerequisites: [Claude Code](https://code.claude.com) installed and logged in
(`claude login`), and a [ZAI GLM Coding Plan](https://z.ai/subscribe) key.
Add `source /path/to/env.sh` to your `.bashrc` if you want the commands
everywhere. (Prefer standalone executables over shell functions? `bin/claude-real`
and `bin/claude-zai` are the same thing.)

## Mode 1 — `claude-real`: your Anthropic subscription

```bash
claude-real "design the module and write the tests"
```

Plain Claude Code on your Pro/Max login. The only thing the wrapper adds is
hygiene: it **unsets** `ANTHROPIC_API_KEY` / `ANTHROPIC_AUTH_TOKEN` /
`ANTHROPIC_BASE_URL` first, because per Anthropic's documented auth
precedence those **outrank your login** — without this, a `claude-zai` call
earlier in the same shell would leave you silently talking to z.ai when you
meant the real thing.

## Mode 2 — `claude-zai`: free Claude coding

```bash
claude-zai "sweep the repo and fix every deprecation warning"
```

Same Claude Code, pointed at z.ai's Anthropic-compatible endpoint — you jump
off Anthropic and use ZAI for coding *and* inference together. With the much
larger token limits, this lane lets you vibe code effectively without limits.
The catches: a little slower, sometimes dumber — but in the ballpark, and in
some cases (front-end work especially) plenty of people rate `glm-5.2` as the
better designer. The wrapper pins the tier map so the `opus` / `sonnet` /
`haiku` aliases resolve to GLM models:

| alias | GLM model |
|---|---|
| opus | `glm-5.2` |
| sonnet | `glm-5-turbo` |
| haiku | `glm-4.7` |

Switch models with `/model opus|sonnet|haiku` — always the alias, never a raw
`glm-*` id (a raw id can persist as your global default and then break your
next `claude-real` session). First launch asks "use custom API key?" once —
say yes.

## Mode 3 — the headline: code with Claude, run on GLM

Your *programs* need inference too — that's the whole reason agents burn
tokens. Mode 3 gives every new project the split by default:

```bash
./new-project.sh ~/code/my-agent-thing
cd ~/code/my-agent-thing
# paste your ZAI key into .env, then prove the wiring end to end:
uv run python check.py --call
# → live glm-5.2 reply: 'ZAI OK'
uv run python example.py "your first prompt"
```

Inside the template: `lab_common/secrets.py` (loads `.env`, nothing else) and
`lab_common/zai.py` (`configure_zai_inference()` — routes the Anthropic SDK /
Claude Agent SDK to GLM and pins the model map). Two imports at the top of
any script and your program's inference bills the flat-fee plan, not your
subscription:

```python
from lab_common.secrets import load_secrets
from lab_common.zai import configure_zai_inference
load_secrets()
configure_zai_inference()
```

Then you develop that project the same way: `claude-real` when you want the
best builder, `claude-zai` when it's volume work.

## The sharp edges (a setup guide that hides them is lying to you)

- **Don't use `glm-5.2[1m]`.** z.ai's own docs suggest that long-context id;
  feeding Claude Code the literal string gets you a 400 — unknown model. Use
  plain `glm-5.2`.
- **Env vars outrank your login.** If Claude Code seems to be answering from
  the wrong provider, some `ANTHROPIC_*` variable is set in your shell. That
  precedence is exactly what these wrappers manage — but it applies to
  anything else you export too.
- **The printed cost line isn't your bill.** On GLM, Claude Code prices
  tokens against a generic table. ZAI is a flat fee; the number is a guess.
- **ZAI limits concurrent agents.** Design your processes to run more
  sequentially, and stay inside the terms of service. Agents have all the
  time in the world — just don't tell them to all work at the same time.
- **Prices move.** Check [z.ai/subscribe](https://z.ai/subscribe) — the only
  number that matters.

---

*From the Black Box AI channel — real, free, runnable repos.
Bring your brain, not your wallet.*

## License

Apache-2.0 · © 2026 Black Box AI · see [LICENSE](LICENSE). Provided as-is, for
learning and real use — no warranty. The Black Box AI name and brand are not
licensed (Apache-2.0 §6); everything else, do what you want with it.
