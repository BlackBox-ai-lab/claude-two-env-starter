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

Everything reads one gitignored `.env`. There is nothing else to configure.

## Install

You need [Claude Code](https://code.claude.com) installed, and a key from a
[ZAI GLM Coding Plan](https://z.ai/subscribe). Then:

```bash
git clone https://github.com/BlackBox-ai-lab/claude-two-env-starter
cd claude-two-env-starter
./setup.sh
```

`./setup.sh` does the whole thing:

1. **Makes your `.env`** — you don't copy anything.
2. **Authorizes Claude Code on your Anthropic plan** — it runs `claude
   setup-token`, opens your browser, and **writes the token into `.env` for
   you**. Nothing to copy or paste. (Say no if you like — plain `claude login`
   is all interactive use needs; the token only matters for headless runs like
   cron or CI.)
3. **Asks for your ZAI key** and saves it. This is the one value you type.

Then:

```bash
source env.sh        # you now have: claude-real, claude-zai, new-project.sh
```

That's it. Your keys live in `.env`, which is gitignored — they never leave your
machine, and nothing is ever printed to your terminal. `./setup.sh` is safe to
re-run: it skips anything you've already set and never overwrites a key.

<details>
<summary>Prefer to do it by hand?</summary>

```bash
cp .env.example .env
```

Open `.env` and paste your key after `ZAI_API_KEY=`. That's the only line you
have to change — every other value already works. `CLAUDE_CODE_OAUTH_TOKEN=` is
optional and only used for headless runs; generate one with `claude setup-token`.
</details>

Add `source /path/to/env.sh` to your `.bashrc` to get the commands in every
shell. (Prefer executables to shell functions? `bin/claude-real` and
`bin/claude-zai` are the same thing.)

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
```

The new project gets its own `.env` — paste your key into `ZAI_API_KEY=` the
same way, then prove the whole thing works end to end:

```bash
uv run python check.py --call
# → live glm-5.2 reply: 'ZAI OK'

uv run python example.py "your first prompt"
```

If you forget the key, `check.py` tells you so in one line instead of throwing a
stack trace at you.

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

## Good to know

- **If Claude Code answers from the wrong provider**, an `ANTHROPIC_*` variable
  is set in your shell — env vars outrank your login. That's exactly what
  `claude-real` and `claude-zai` manage for you. Use them and it's a non-issue.
- **The cost line Claude Code prints isn't your bill.** On GLM it's priced
  against a generic table. ZAI is a flat fee — the number is a guess, ignore it.
- **Don't run a swarm.** ZAI limits concurrent sessions. Let agents run longer
  rather than all at once, and stay inside the terms of service.
- **Prices move.** [z.ai/subscribe](https://z.ai/subscribe) is the only number
  that matters.

---

*From the Black Box AI channel — real, free, runnable repos.
Bring your brain, not your wallet.*

## License

Apache-2.0 · © 2026 Black Box AI · see [LICENSE](LICENSE). Provided as-is, for
learning and real use — no warranty. The Black Box AI name and brand are not
licensed (Apache-2.0 §6); everything else, do what you want with it.
