# Benchmarks

> **Status: self-reported, not an official leaderboard submission.**
> Every number on this page ships with its measurement conditions attached. Read the next section before reading any table.

*Sema is a self-hostable, Claude Code-grade terminal agent. This page is the complete set of benchmark numbers we publish, each with the exact conditions that produced it.*

---

## How to read this page — one iron rule

This page contains **two data sets measured under two different protocols**. They are kept in separate tables, and they must never be compared against each other.

- **Table A** (below) is our own controlled comparison: same machine, same model, same dataset, same harness, **k=1 single runs**. It isolates exactly one variable — the agent.
- **Table B** (appendix, end of page) is the official Terminal-Bench 2.0 leaderboard: **each task is run at least 5 times and the scores averaged**, results are verified by the Terminal-Bench team, and every row uses a different model.

A single-run `x/89` score and a ≥5-trial averaged percentage are **different measurements**. Nothing in Table B ranks, validates, or refutes anything in Table A — and nothing in Table A implies a position on the official board.

---

## Table A — Controlled comparison (our runs)

Same machine. Same model. Same dataset. Same harness. Only the agent changes.

| Agent | Best score | Conditions |
|---|---|---|
| **Sema (engine v1.261)** | **60/89 (67.4%)** | peak single run, k=1 |
| Claude Code v2.1.201 (same model, same harness, our run) | 54/89 (60.7%) | best of 3 runs, identical machine / model / dataset / harness |
| Sema stable band (recent versions) | 54–60/89 | k=1 per-leg natural variance ±3–4 tasks |

**Shared conditions for every row:**

- Dataset: `terminal-bench@2.0`, commit `69671fb`, full 89-task suite — no task selection, no exclusions
- Model: `deepseek-v4-pro` for both agents (200k context window / 32k max output tokens)
- Harness: self-hosted Harbor harness, identical configuration for both agents
- Sampling: k=1 per run — one attempt per task, no retries within a run

### Version evolution at the same anchor

All legs below are k=1 single runs against the same model, dataset, and harness. The headline rows (Sema 60 and Claude Code 54) ran on the same physical machine; the v1.263 leg ran on a different machine of the same class (marked below):

| Leg | Score |
|---|---|
| Sema engine v1.261 | 60/89 |
| Sema engine v1.263 | 55/89 (different machine, same class) |
| Sema engine v1.267 + prompt-regression hotfix (fix later released in v1.271) | 54/89 |
| Claude Code v2.1.201 (our run, best of 3) | 54/89 |

Single-run scores move ±3–4 tasks between legs from run-to-run nondeterminism alone. That is why we publish the band (54–60), not just the peak.

### What this table shows — and what it does not

Both agents drove the identical model on the identical machine through the identical harness, so the delta between rows is attributable to the agent scaffold. That is the entire point of this table. It is a fair comparison, but it is **our own run** of Claude Code v2.1.201 — not Anthropic's numbers, and not the official board's numbers (the official 2.0 board lists Claude Code with Opus 4.6 at 58.0% under the official ≥5-trial protocol, a different measurement — see the appendix). Both headline figures are maxima: Sema's 60 is the peak of its recent legs; Claude Code's 54 is the best of 3 runs — peak-vs-best, stated explicitly. Given k=1 variance of ±3–4 tasks, Sema's stable band (54–60) overlaps Claude Code's best-of-3 result; **we do not claim a statistically significant lead from k=1 data**.

---

## Methodology — full disclosure

**Dataset.** Terminal-Bench 2.0 at commit `69671fb`, the full 89-task suite. No task selection, no task exclusion, no per-task tuning.

**Harness.** Self-hosted [Harbor](https://github.com/harbor-framework/harbor) harness — the official Terminal-Bench harness. Both agents in Table A ran through the same harness configuration. Pass/fail per task is decided by the benchmark's own verifiers, not by us.

**Model.** `deepseek-v4-pro` for both agents, 200k-token context window, 32k max output tokens. One model, held constant — Table A measures agent scaffolds, not models.

**Sampling.** k=1: each run gives every task exactly one attempt. We report Sema's peak run (60/89), its recent band (54–60/89) across versions, and Claude Code's best of 3 runs (54/89) — two of the three were full-suite runs and one was a 39-task partial rerun; the best full-suite run scored the reported 54/89. Any reading of Table A that ignores the ±3–4 task band is a misreading.

**Environment.** The headline comparison rows (Sema v1.261 and Claude Code) executed on the same physical machine; the v1.263 evolution row ran on a different machine of the same class and is excluded from same-machine claims. [TODO-verify: whether to publish the hardware spec of the runner — pending a disclosure-scope decision]

**Scoring.** Score = tasks passed / 89. A task counts as passed only if the benchmark's own verifier passes it.

**What we did not do.** We did not average multiple trials per task (the official protocol). We did not tune per-task. We did not cherry-pick a subset. We did not pair either agent with a model it could be presumed to be optimized for. The full 89-task suite ran end-to-end every time.

---

## Honest boundaries

We would rather under-claim than over-claim. The following applies to every Sema number on this page:

- **Self-reported, not an official leaderboard submission.**
- **k=1 single-run variance is ±3–4 tasks; 60 is the peak sample, 54–60 is the recent band.**
- **The official board uses ≥5-trial averages — our x/89 single-run figures are a different measurement.**
- **The Claude Code comparison in Table A is our own run of CC v2.1.201 on the identical machine + model + harness** — fair, but not Anthropic's numbers; the official board shows Claude Code + Opus 4.6 at 58.0%.
- **No cross-model claims.** Every Table A number was produced with a single model (`deepseek-v4-pro`). We make no claims about how either agent performs with other models.
- **Harness and attribution docs are open — reproduce or refute us.** The self-hosted Harbor harness adapter lives in [sema-core `tb/`](https://github.com/sema-agent/sema-core/tree/main/tb).

---

## Appendix: Table B — Official Terminal-Bench 2.0 leaderboard (industry reference only)

> **⚠️ Models differ per row; the official board averages ≥5 trials per task — do not compare these numbers directly with Table A.**

Official protocol: each task is run **at least 5 times** and the pass rates averaged; results are **verified by the Terminal-Bench team**. New submissions now target the **2.1 board**. Figures below were collected from the official 2.0 board on **2026-07-13**. [TODO-verify: whether the 2.0 board is formally marked frozen — the live page did not state this explicitly at collection time]

| Rank | Agent | Model | Score | Submitted | Source |
|---|---|---|---|---|---|
| #1 | NexAU-AHE | GPT-5.5 | 84.7% ±2.1 | 2026-05-14 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=NexAU-AHE) |
| #2 | LemonHarness | multiple models | 84.5% ±2.6 | 2026-05-14 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=LemonHarness) |
| #3 | Capy | GPT-5.5 | 83.1% ±2.1 | 2026-05-14 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=Capy) |
| #4 | Codex CLI | GPT-5.5 | 82.2% ±2.2 | 2026-04-23 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=Codex%20CLI) |
| — | Terminus 2 | GPT-5.3-Codex | 64.7% ±2.7 | 2026-02-05 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=Terminus%202) |
| — | Claude Code | Opus 4.6 | 58.0% ±2.9 | 2026-02-07 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=Claude%20Code) |
| — | OpenHands | Opus 4.5 | 51.9% ±2.9 | 2026-01-04 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=OpenHands) |
| — | OpenCode | Opus 4.5 | 51.7% (no error bar published on the board) | 2026-01-12 | [official board, filtered](https://www.tbench.ai/leaderboard/terminal-bench/2.0?agents=OpenCode) |

Notes on Table B:

- ± values are the **official board's error bars**, reproduced as published.
- On the 2.0 board, Codex CLI at #4 is the highest-scoring mainstream CLI agent.
- Filter URLs follow the board's `?agents=<Name>` pattern. [TODO-verify: exact URL slugs for multi-word agent names — confirm each filter link resolves on the live page before publishing]
- Submission dates are as shown on the board at collection time (2026-07-13); re-verify each against the live page before publishing.

**Agents not on the official 2.0 board.** Kimi CLI and aider do **not appear** on the official 2.0 board. The Kimi K2.5 model does appear under other harnesses on the official board (e.g. Terminus 2 + Kimi K2.5 = 43.2% ±2.9). Kimi's self-published figures (66.7 / 69.7) are **vendor-reported, not board-verified**, and should not be read as leaderboard results.

---

## What's next

The Terminal-Bench 2.1 board is open for submissions, and a Sema submission under the official protocol (≥5 trials per task, Terminal-Bench-team verification) is planned. We are not committing to a date — it ships when it meets the official submission discipline, not before. Until then, treat every Sema number on this page as exactly what the label says: a self-reported, single-run, fully-conditioned measurement.

---

*Claude Code is a product of Anthropic and is referenced here for comparison purposes only (nominative use). No affiliation or endorsement is implied. All other agent and model names belong to their respective owners.*
