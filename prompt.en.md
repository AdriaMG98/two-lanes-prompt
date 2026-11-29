I want to set up a way of working with AI agents that has TWO LANES. Before writing anything,
ask me whatever you need (which repos I have, on which machines and operating system, whether I
use GitHub or another platform, which CI, which agent harness I use) and propose a phased plan.
Don't start the next phase without my OK.

## Underlying idea
- Effort goes, in this order: 1) code and architecture that make the mistake impossible, 2) lint,
  types and tests, 3) verifying by actually running things, 4) and last and least: rules in prose
  (AGENTS.md, skills).
- Every correction I make to an agent should end up as an automatic check.
- "Autonomy without validation is theatre": every task states what is GOOD, what is BAD and what
  NOT TO TOUCH.
- Freedom according to the worst case: harmless changes merge on their own, dangerous ones I
  approve.

## Lane 1 — CONTEXT repo (the second brain)
A git repo with notes, memory, plans and the agents' instruction files.
- You work DIRECTLY on main. No branches, no PRs, no heavy CI.
- An automatic sync (systemd timer, cron or launchd; every ~1 min) does: commit what changed
  → pull --rebase → push. If there's a conflict that doesn't merge on its own, NOTHING is lost:
  it leaves the rebase unapplied, keeps committing locally and warns me when I open the next
  session.
- Minimal safety net BEFORE the automatic commit (not only before the push, or the secret is
  already in the history): syntax check of the scripts that change (bash -n, node --check…),
  secret scanner (if a file looks like a key, it isn't committed and I get a warning) and a size
  cap (e.g. 20 MB; big files go to other storage).
- Notes in Markdown with frontmatter (name, description, type). A deterministic search in code
  (a simple MCP server: grep + ranking by frontmatter) so agents ASK instead of reading whole
  indexes. Whatever they learn goes in as a draft, and another agent reviews and promotes it.
- Code repos live INSIDE this folder but are in the context repo's .gitignore: that way agents see
  everything from one place, but each repo has its own git. The sync refuses to commit a nested
  repo that isn't ignored.

## Lane 2 — CODE repos
- Never straight to main: branch (one git worktree per task) → PR (or merge request). main is
  protected on the platform, not just by habit.
- Every PR carries a CARD in its body: Task (my words), Good, Bad, Don't touch, Evidence
  (screenshots, test output). Two brakes: a harness hook that refuses to open the PR if the card
  is missing (if your harness has no hooks, skip it) and a CI check that fails if it's missing,
  which also covers PRs opened from the web.
- CI on every PR: lint, types, tests, build. If it's red, it isn't even reviewed.
- AI reviewer that ONLY runs with green CI: an agent in non-interactive mode (`claude -p`,
  `codex exec` or whatever you use), with the best model and a clean context. It reads the card,
  the diff and a short `criteria.md` file in the repo. It returns JSON: APPROVED /
  APPROVED_WITH_WARNINGS / BLOCKED (it must cite which criterion is broken) / NO_TASK, with a
  criterion → evidence table. It comments the verdict on the PR. A new commit invalidates the
  previous verdict and triggers a new review.
- Risk levels by path (`levels.json` with low/medium/high globs). High risk (auth, payments,
  deployment, the reviewer itself, the guards) I always merge myself.
- Phases: first IN SHADOW mode (comments but doesn't merge) for two weeks, measuring how often it
  matches what I would have done; I write down my decision BEFORE seeing the reviewer's. With
  ≥90 % agreement on low risk and a minimum sample we agree on, auto-merge is turned on for low
  risk; then medium.
- If the reviewer flags the same thing twice, it proposes turning it into a lint rule or test, and
  that criterion leaves `criteria.md` (pruning). The goal is less and less left to review in prose.
- Every tool that acts outward (commenting, merging, deploying) is dry-run by default and only
  acts with an explicit flag (e.g. `--publish`).

## Rules for you while you build it
- Secrets never in git (.env outside the repo).
- Test each piece with a real case (a test PR, a conflict provoked between two clones, a fake
  secret the sync must stop) and show me the evidence.
- When you're done, leave me a short README for each lane and how to switch off each automation.
