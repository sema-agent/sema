<div align="center">

<img src="assets/logo.svg" alt="Sema" height="72">

**Your own Claude Code-grade agent — in the terminal, on the web, on your own cloud.**

[![npm](https://img.shields.io/npm/v/%40sema-agent%2Fcli)](https://www.npmjs.com/package/@sema-agent/cli)
[![license: BUSL-1.1](https://img.shields.io/badge/license-BUSL--1.1-blue)](#license)
[![core tests](https://img.shields.io/badge/core_tests-5%2C216_passing-brightgreen)](#why-sema)
[![terminal-bench 2.0](https://img.shields.io/badge/terminal--bench_2.0-60%2F89_(k%3D1)-orange)](./BENCHMARKS.md)

<!-- HERO GIF: assets/hero.gif -->

[Quick start](#quick-start) · [Why Sema](#why-sema) · [Benchmarks](#benchmarks) · [Comparison](#how-sema-compares) · [Ecosystem](#ecosystem) · [License](#license)

[中文](./README.zh-CN.md)

</div>

---

## What is Sema

Sema is a coding agent that runs in your terminal — a Claude Code-grade tool surface, interactive REPL, permission modes, and sub-agents, driven by any model you choose. The engine behind it is a library, [`@sema-agent/core`](https://github.com/sema-agent/sema-core): embed the same agent loop, memory, and durable checkpoints in your own product. And the whole stack self-hosts — one command deploys web, server, and isolated execution to your own machine or cluster, with the CLI and the web UI sharing the same sessions.

## At a glance

<img src="assets/overview.svg" alt="Sema at a glance: CLI, Web UI, and CI/SDK frontends connect to one brain (server + engine with memory, durable checkpoints, multi-agent, observer, and policy/HITL approvals), which drives isolated execution — local shell, sandboxed unit, or remote runner. Runs on your laptop, a single Docker node, or your k8s cluster." width="100%">

<details>
<summary>Text version</summary>

```
  Frontends              Brain                    Execution
  ─────────              ─────                    ─────────
  CLI (sema)  ──┐   ┌─  Server + Engine  ─┐   ┌─  local shell
  Web UI      ──┼──▶│   memory            │──▶├─  sandboxed unit
  CI / SDK    ──┘   │   checkpoints       │   └─  remote runner
                    │   multi-agent       │
                    │   observer          │
                    └─  policy / HITL    ─┘

  Runs on: your laptop ── a single node (Docker) ── your k8s cluster
```

</details>

## Quick start

### In your terminal

```sh
npm install -g @sema-agent/cli

# Point sema at any OpenAI-compatible endpoint you control or pay for.
# (Or just run `sema` — the first-run setup wizard walks you through it.)
export OPENAI_BASE_URL=https://your-llm-endpoint/v1
export OPENAI_API_KEY=your-key

sema "fix the failing test in this repo"
```

That's it. No account, no sign-up, no default cloud — the agent runs locally and talks only to the model endpoint you configured.

#### One-line install

If you prefer, the install scripts do the same npm install with checks (Node.js ≥ 18 detection, post-install verification) — nothing more:

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh | sh
```

Windows (PowerShell):

```powershell
irm https://raw.githubusercontent.com/sema-agent/sema/main/install.ps1 | iex
```

#### Upgrading from an older install

If `npm install -g` fails with `EEXIST: file already exists ... bin/sema`, an older package (e.g. the deprecated `@sema-ai/cli`) still owns the `sema` command. Remove it first, then reinstall — don't use `--force`:

```sh
npm rm -g @sema-ai/cli   # or whichever old package `npm ls -g` shows
npm install -g @sema-agent/cli
```

#### Windows note

- **Requirements**: Node.js ≥ 18 (`winget install OpenJS.NodeJS.LTS`, or the [nodejs.org](https://nodejs.org/en/download) installer) and PowerShell 5+.
- **Execution policy**: in PowerShell, `sema` resolves to a `sema.ps1` shim, and the default `Restricted` policy on Windows 10/11 clients rejects it with "running scripts is disabled". Any one of these fixes it: use `cmd.exe` (which runs `sema.cmd`), call `sema.cmd` explicitly from PowerShell, or run `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`. (Piped installs via `irm ... | iex` are not affected — they execute in-memory.)
- **PATH**: with the standard Node.js installer this just works (`%APPDATA%\npm` is already on `PATH`). Portable Node, nvm-windows, or a custom prefix: add the directory printed by `npm config get prefix` to `PATH` — on Windows the command shims live in the prefix directory itself, not in `prefix\bin`.
- **Environment variables** use PowerShell syntax (the `export` lines above are for POSIX shells):

  ```powershell
  $env:OPENAI_BASE_URL = "https://your-llm-endpoint/v1"
  $env:OPENAI_API_KEY  = "your-key"
  ```

  (In `cmd.exe`: `set OPENAI_API_KEY=your-key`.)
- **Corporate proxies / mirror registries**: mirrors can lag behind npmjs on fresh releases. If the install can't find the latest version, add `--registry=https://registry.npmjs.org`.

### On your own cloud

Want the same agent behind a URL — web UI, durable sessions, approvals from your phone, isolated execution? Deploy the full stack to your own machine or cluster with one command (Docker single-node or Kubernetes): **[sema-agent/sema-deploy](https://github.com/sema-agent/sema-deploy)**.

<img src="assets/architecture.svg" alt="Sema deployment architecture: the CLI and Web UI share sessions through a self-hosted sema server (engine core plus a durable session store), which dispatches work to isolated execution lanes — local shell, sandboxed unit, or remote runner. A registry/config center is an optional, also self-hosted, component. Everything self-hosted — no default cloud." width="100%">

Then point your CLI at *your* deployment — there is no default endpoint; you always pass your own address:

```sh
sema cloud login --registry https://sema.your-domain.example
```

## Why Sema

### Claude Code-grade

The CLI is built and continuously verified against the real Claude Code experience: streaming REPL, slash-command palette, `@file` mentions, `/permissions` / `/model` / `/effort` panels, permission-mode cycling with `Shift+Tab`, background runs with `Ctrl-B`, prompt stash, `$EDITOR` hand-off — all covered by true-PTY terminal tests, not just component snapshots. On terminal-bench 2.0 the engine scores **60/89** in our self-hosted runs (see [Benchmarks](#benchmarks) for exact conditions and variance — we publish the whole methodology).

### Yours

Bring your own model and your own infrastructure. Sema speaks to any OpenAI-compatible endpoint and to the Anthropic API — no API-key lock-in, no mandatory account. And no phone-home: nothing leaves your machines unless you configured it to.

### Production-grade

This is not a weekend wrapper around a chat endpoint. The numbers, across the stack:

| | |
|---:|---|
| **5,216** | tests passing in the core engine's public tree |
| **80+** | true-PTY terminal test suites covering the CLI |
| **38+** | research papers cited in the engine's design docs |
| **340+** | versions released across the stack |

Under the hood: durable checkpoints (a task can suspend on one replica and resume on another), human-in-the-loop approvals with tamper-evident decision binding, long-term memory, multi-agent workflows, and an observer layer that supervises running agents.

### Cloud, when you want it

The same engine that runs in your terminal runs server-side. Start a session in the CLI and continue it on the web — it is one session, not a sync hack. Execution is split into isolated units, so file and shell operations happen in a sandbox, not on your server. Tasks survive disconnects: close your laptop, the run keeps going, reconnect and catch up.

## Benchmarks

Controlled comparison — same machine, same model, same harness, self-hosted:

| Agent | Best score | Conditions |
|---|---|---|
| **Sema (engine v1.261)** | **60/89 (67.4%)** | terminal-bench 2.0, full 89 tasks, deepseek-v4-pro, k=1 single run, self-hosted Harbor harness |
| Claude Code v2.1.201 (same model, same harness, our run) | 54/89 (60.7%) | best of 3 runs, identical machine/model/dataset |
| Sema stable band (recent versions) | 54–60/89 | k=1 per-leg natural variance ±3–4 |

Honest fine print: these are **self-reported, single-run (k=1)** numbers — 60 is the peak sample, 54–60 the recent band. The Claude Code row is **our own run** of CC v2.1.201 on identical machine+model+harness (a fair like-for-like, but not Anthropic's numbers). The official terminal-bench leaderboard averages **≥5 trials per task** — a different measurement; do not compare our single-run figures against it directly. Official-board reference scores, the full methodology, and everything you need to reproduce or refute us: **[BENCHMARKS.md](./BENCHMARKS.md)**.

## How Sema compares

| | Sema | Claude Code |
|---|---|---|
| Source | Engine and deploy stack source-available (BUSL-1.1); CLI distributed on npm | Closed source |
| Models | Any OpenAI-compatible endpoint, or the Anthropic API | Anthropic models |
| Cloud | Self-hosted, one command, CLI + web share sessions | Managed (claude.ai) |
| Engine as a library | Yes — `@sema-agent/core` | Agent SDK |

Third-party cells reflect each project's public documentation. The full feature matrix — including opencode and Kimi CLI, with a source link per cell — is in **[COMPARISON.md](./COMPARISON.md)**.

## Ecosystem

| Repository | What it is | Status |
|---|---|---|
| [sema-agent/sema](https://github.com/sema-agent/sema) | This repo — home of the `sema` CLI: releases, documentation, issues; ecosystem hub | Public |
| [sema-agent/sema-core](https://github.com/sema-agent/sema-core) | The agent engine, published as [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) | Public |
| [sema-agent/sema-deploy](https://github.com/sema-agent/sema-deploy) | One-command self-hosted deployment (Docker single node or k8s) | Public |
| sema-service | Server and orchestration layer | Coming soon |
| sema-web | Web frontend | Coming soon |

## Development

The `sema` CLI is distributed as [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) on npm (BUSL-1.1). Its source tree is not published in this repository today — this repo is the CLI's home for releases, documentation, and [issues](https://github.com/sema-agent/sema/issues). The CLI is continuously verified with true-PTY terminal tests: UI work is not considered done without real terminal coverage.

Engine development happens in the open in [sema-core](https://github.com/sema-agent/sema-core); deployment tooling in [sema-deploy](https://github.com/sema-agent/sema-deploy).

## License

[BUSL-1.1](./LICENSE):

- **Free** for personal, educational, research, and other non-commercial use.
- **Commercial production use requires a commercial license** — see [LICENSE](./LICENSE) or open an issue to get in touch.
- **Converts to Apache-2.0 on 2030-07-13.**

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=sema-agent/sema&type=Date)](https://star-history.com/#sema-agent/sema&Date)

---

*Claude Code is a product of Anthropic. Sema is an independent project, not affiliated with or endorsed by Anthropic; the name is used only to identify what we compare against.*
