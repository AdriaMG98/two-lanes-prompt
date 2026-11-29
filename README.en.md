# two-lanes-prompt — a second brain and repos with a reviewer, in one prompt

[Castellano](README.md) · **English**

## The problem

When you work with AI agents every day you end up with two kinds of things in git, and you treat
both badly:

- **Notes, memory, plans and the agents' instructions.** They change every minute, from several
  machines and several agents. Running them through branches and PRs is red tape; not versioning
  them means losing them.
- **Code.** Here an agent pushing straight to `main`, or a PR nobody checks against what you
  asked for, really does cost you.

Setting both up properly (automatic sync with a safety net, task cards, CI, an AI reviewer in
shadow mode before you let it merge) takes days of trial and error.

## The solution

A prompt you paste into your coding agent (Claude Code, Codex, OpenCode or whatever you use) in
the folder where you want to set it up. The agent **asks you first** (repos, machines, platform,
CI, harness) and proposes a phased plan; it doesn't move to the next phase without your OK.

| Lane | What it is | What the prompt asks the agent for |
|---|---|---|
| 1 · Context | The second brain: notes, memory, plans, `AGENTS.md`… | Straight on `main`. A sync every ~1 min (commit → `pull --rebase` → push) that loses nothing on a conflict and warns you. Before every commit: syntax check, secret scanner and a size cap. Notes with frontmatter and a deterministic search (a simple MCP server). Code repos inside, but in `.gitignore`. |
| 2 · Code | Your real repos | One worktree per task, and a PR. A card in every PR (Task, Good, Bad, Don't touch, Evidence), enforced by a hook and by CI. Full CI. An AI reviewer that only runs on green CI and returns a JSON verdict citing criteria. Risk levels by path, two weeks in shadow mode, and auto-merge only for low risk once it agrees with you ≥90 % of the time. Anything that acts outward is dry-run unless given a flag. |

The underlying idea fits in one line: effort goes first into making the mistake impossible (code,
lint, tests, actually running things) and last and least into rules in prose; every correction
you make to an agent ends up as an automatic check.

## Contents

| File | What it is |
|---|---|
| [`prompt.en.md`](prompt.en.md) | The prompt in English. Paste it as is: no code fences. |
| [`prompt.es.md`](prompt.es.md) | The same prompt in Spanish, with the same structure. |
| [`demo/demo.sh`](demo/demo.sh) | Hands it to `codex` or `claude` with no write access and none of your configuration, and shows their first answer. |
| [`pruebas/comprobar.sh`](pruebas/comprobar.sh) | Checks that both prompts say the same thing and paste without breaking. |

## Installation

There's nothing to install: it's text.

```bash
git clone https://github.com/AdriaMG98/two-lanes-prompt.git
```

## Usage

1. Open your agent in the folder that will be the root (the context repo's folder).
2. Paste the contents of `prompt.en.md` (or `prompt.es.md`).
3. Answer its questions and give the OK phase by phase. Each phase must end with evidence: a
   conflict provoked between two clones, a fake secret the sync stops, a test PR.

A non-interactive agent works too: `codex exec - < prompt.en.md` or
`claude -p "$(cat prompt.en.md)"`.

Tweak it before pasting: the 90 % threshold, the two weeks in shadow mode or the 20 MB cap are
starting points, not dogma.

## Demo

Real output of `bash demo/demo.sh en codex`, in an empty folder, with `HOME` and
`GIT_CONFIG_GLOBAL` empty (the agent sees none of your configuration). Note what it does first:
it asks and waits for your OK, without writing a single file. The exact answer changes on every
run.

The demo isolates the agent on its own: it does not load your settings, MCP servers, hooks or
global instructions (`AGENTS.md`, `CLAUDE.md`), and only reuses your login. If the agent fails
(for example, because you are not logged in), the demo exits with its error code and shows you the
last lines of its log. A hung agent is stopped after 600 s (`DEMO_TIMEOUT=<seconds>` changes it).

<details>
<summary>Show the full answer</summary>

I’ll wait for your answers and explicit approval before writing files, changing settings, or running setup commands. I’ll ask for your OK again at each phase boundary.

## What I need from you

1. **Repos and hosting.** Which repo should pilot the CODE lane? For it and the CONTEXT repo, what are the repo name, local path if it exists, hosting platform, and default branch? Should CONTEXT be a new private repo or an existing one? Which other code repos should eventually live inside it?
2. **Machines.** Which machines will edit CONTEXT, and what OS does each run? Which should run the minute-by-minute sync? For the first pilot, where should I make changes and run the conflict test?
3. **CI and permissions.** What CI does the pilot use, and what commands currently run lint, type checks, tests, and the build? Who can change branch protection and configure CI credentials? A pointer to an existing workflow is enough. Please share credential locations or secret names only.
4. **Agents.** Which harnesses do you use interactively, and which should run the non-interactive reviewer? Do you already have a reviewer model and authentication method in mind? Which harnesses should use the CONTEXT search MCP server?
5. **Risk and calibration.** Beyond auth, payments, deployment, reviewer code, and guards, are there paths that must always require your approval? Where would you like to record your verdict before seeing the reviewer’s? I propose a minimum of **20 low-risk and 20 medium-risk PR revisions**, evaluated per tier, with **at least 90% agreement** and zero cases in the qualifying sample where the reviewer’s verdict would permit merging something you would block. Does that fit your PR volume?

## Proposed phases

| Phase | Work | Evidence for your approval |
|---|---|---|
| **1. Design the pilot** | Map the repos, machines, CI, and harnesses. Agree on risk defaults, the CARD format, and how to record blind verdicts. For each task, define Good, Bad, and Don’t touch. Map each correction to an enforceable check, starting with architecture and working down to prose. | Pilot scope, protected paths, and acceptance cases you can approve before implementation. |
| **2. Build CONTEXT** | Set up direct-to-`main` sync, pre-commit syntax, secret, size, and nested-repo guards, deterministic MCP search, and draft promotion by a second agent. On a rebase conflict, abort the rebase, preserve local commits, keep accepting local commits, and surface a warning at the next session. | A real two-clone conflict with local work preserved, a fake secret rejected before commit, checks for the other guards, and a draft promoted through the review flow. |
| **3. Build CODE in shadow mode** | Protect `main`, use one worktree per task, enforce the CARD in CI and in harnesses that support hooks, and run the clean-context reviewer only after green CI. Require a fresh verdict for the current PR revision. Outward tools default to dry run. The shadow workflow explicitly enables comment publication after your verdict is recorded. | Real test PRs showing the missing-CARD and red-CI gates, a published verdict on green CI, and invalidation and re-review after a new commit. |
| **4. Measure for two weeks** | Compare your recorded decisions with the reviewer’s by risk tier. When the same issue is flagged twice, propose a lint rule or test and retire the prose criterion once the automated check is enforced. | Agreement counts, disagreements, and the qualifying sample for each tier. If a tier falls short, it stays in shadow mode. |
| **5. Enable low-risk auto-merge** | Proceed only after the low-risk gate passes and you approve. Exercise the merge path on the pilot and verify that high-risk changes still require your merge. | A real low-risk test merge, a high-risk PR held for you, and a tested switch-off procedure. |
| **6. Consider medium-risk auto-merge** | Apply the medium-risk gate and ask for a separate approval. Keep high-risk merges manual. Leave a short README for each lane covering the workflow, evidence, and how to disable each automation. | Medium-risk gate results, a test merge if approved, and both READMEs. |

Please answer the questions and tell me whether you approve **Phase 1 only**. Unknowns are fine. We can resolve them during the design phase.

</details>

## Tested for real

An agent answering well on the first turn isn't enough. The whole prompt was tested on a clean
machine: Codex (`codex exec`), in an empty folder with a temporary `HOME`, inside a sandbox that
only let it write there, with the OK given upfront for every phase and no GitHub or cloud CI
(local `git --bare` remotes and CI as a script).

| Piece | What was checked |
|---|---|
| Sync between two clones | Conflict provoked on the same file: `main` kept the local commits, the next cycle kept committing and, once resolved, the rebase went through cleanly. A non-overlapping remote change merged on its own. |
| Safety net before commit | A fake secret, a file over 20 MiB, a `.js` and a `.sh` with syntax errors, and a nested repo that wasn't ignored were all left out; the secret didn't even reach git's object store. |
| Notes and MCP | A real agent session queried the search MCP server; a draft was promoted by a second identity. |
| PR card | The harness hook refused to open a PR with an incomplete card; the CI check returned `SIN_ENCARGO` (NO_TASK). |
| CI and reviewer | The remote rejected a direct push to `main`. A regression turned CI red and the reviewer didn't run; after reverting it, the reviewer (another `codex exec` with a clean context) returned `APROBADO` (APPROVED) for the new commit. The high-risk PR came out `BLOQUEADO` (BLOCKED). Comments in dry-run only. |
| Thresholds | In an isolated copy, 80 % agreement didn't turn on auto-merge and 90 % with the minimum sample did. |

(That run used the Spanish prompt, so the verdicts came out in Spanish.)

What couldn't be tested there: the real two weeks in shadow mode and live timers (there was no
user systemd; the units passed `systemd-analyze verify` and the sync was run by hand).

The first test, with the previous version of the prompt, was used to fix it: it now asks for the
safety net **before** the commit (not before the push, when the secret is already in the
history), a CI check for the card on top of the hook (it covers harnesses without hooks and PRs
opened from the web), writing down your decision before seeing the reviewer's, a new commit
invalidating the verdict, and it no longer assumes Claude Code, GitHub or systemd.

## Tests

`bash pruebas/comprobar.sh` checks 58 things: that both prompts have the same sections, in
the same order and with the same number of bullets; that neither has lines over 100 characters,
tabs or code fences (so they paste without breaking); that both ask for what this README promises
(sync with `pull --rebase`, safety net before the commit, card, verdicts, levels, shadow mode,
`--publish`…); and that the READMEs' links exist. The script's messages are in Spanish
(*ok* / *FALLA* = "fails", *RESUMEN* = "summary").

## Verify the install

```bash
cd two-lanes-prompt
bash pruebas/comprobar.sh | tail -1
# RESUMEN: 58/58

bash demo/demo.sh en codex | head -3     # or: bash demo/demo.sh en claude
# (the agent asks you questions and proposes phases; it writes nothing)
```

Rather have your agent set it up? A step-by-step guide for Claude Code, Codex and other agents is coming soon at [adriamartinez.es](https://adriamartinez.es).

## Where the ideas come from

- Lauren Tan, "All Code Is Slop (Except Mine)": https://www.youtube.com/watch?v=O_zcc6Xl12g —
  prose is the last layer; every correction becomes a check.
- "How Ramp engineers work with AI agents at every step": https://www.youtube.com/watch?v=i4odXOmgMLw
  — per-team criteria that get pruned, autonomy according to the worst case, models in shadow.
- "How Salesforce uses Claude Code": https://www.youtube.com/watch?v=4ZsVR-6YOzs — "autonomy
  without validation is theatre", the criterion → evidence table.

## License

MIT. See [LICENSE](LICENSE). Made by Adrià Martínez.
