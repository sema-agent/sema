<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo.svg" alt="Sema" height="72">
</picture>

### Put agent teams to work. You hold the signal.

[![npm version](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=0B7D56)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=3D4A44)](https://www.npmjs.com/package/@sema-agent/cli)
[![license](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-9A5B00)](#license)

[Install](#install) · [Architecture](#architecture) · [Packages](#packages) · [Numbers](#numbers) · [License](#license) · [Roadmap](./ROADMAP.md) · [中文](./README.zh-CN.md)

</div>

---

Sema is an agent system you install on your own machines. Use it in your terminal, run it as a service for batches of tasks, or embed its engine in your own product. You bring the model. You decide what is allowed, what has to ask first and what is refused. A task can stop, and it can pick up again on another machine.

The name is the Greek word for signal (σῆμα), the root of *semaphore* and *semantic*. Every action an agent takes has to pass a signal, and you are the one who sets it.

<a name="install"></a>

## Install in one line

macOS and Linux:

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh | sh
```

Windows, PowerShell 5 or later:

```powershell
irm https://raw.githubusercontent.com/sema-agent/sema/main/install.ps1 | iex
```

npm, if you already run Node.js 22.19 or later on the 22 line, or 24 and up:

```sh
npm install -g @sema-agent/cli
```

The script installs into `~/.sema` (on Windows, `%LOCALAPPDATA%\Sema`). It needs no sudo, leaves your system Node.js and your global npm packages alone, and edits no shell config unless you pass `--modify-path`. When the machine has no suitable Node.js, it downloads the official build into its own folder and checks the sha256 before unpacking. It sends nothing anywhere; the only network traffic is the downloads themselves.

You can read it before you run it. The whole script sits in one function that is called on the last line, so a download cut off halfway runs nothing.

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh -o install.sh
less install.sh
sh install.sh --dry-run     # prints the plan, writes nothing to disk
sh install.sh
```

| Switch | What it does |
|---|---|
| `--dry-run` | Print the plan and the commands, change nothing |
| `--region=cn` | Use the npmmirror registry and Node.js mirror; the default `auto` probes and picks |
| `--version <x>` | Install a specific version |
| `--uninstall` | Remove the program; your settings and sessions in `~/.sema` stay |
| `--help` | List every switch and environment variable |

What has been tested: `install.sh` on macOS arm64. Linux x64 and arm64 with glibc go through the same code; Alpine and Termux need your own Node.js plus `--use-system-node`. `install.ps1` mirrors the shell script and has not been run on a real Windows machine yet, so start with `-DryRun` there and [tell us what you see](https://github.com/sema-agent/sema/issues/new/choose). On Windows the Bash tool needs Git for Windows.

## Three steps after install

1. **Run `sema`.** The first run opens a setup wizard. Pick a language and a theme, then connect your model with three values: a model ID, a base URL and an API key. Any OpenAI-compatible endpoint works, and so does the Anthropic Messages API. Sema ships no key and has no default model.
2. **Trust the folder.** Sema asks whether it may work in the current directory. The choice selected by default on that screen is to exit, so move to the trust option before you press Enter.
3. **Give it a task.** Type what you want done. When it wants to edit a file or run a command, it shows you the request and waits for your answer. For scripts and pipes, `sema -p "your prompt"` runs once and exits.

`sema doctor` prints the version, the install path and any failed check. If you come from Claude Code, `sema import` brings your data over, and Sema reads the same instruction files (`CLAUDE.md`), settings files, plugins and hooks.

<a name="architecture"></a>

## One agent, four parts

The most capable agent harnesses today are rented. The model, the loop, the session history and the control plane all sit with someone else. Sema gives you a harness of that class as software you install, and each of its four parts can be taken out and replaced.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="One agent, four parts. The Brain (your model) proposes a tool call. The Signal decides: allow, ask or deny. Allowed actions run in the Hands, an execution environment you choose. The Session runs underneath all three as one line where every step is recorded in external storage." width="100%">
</picture>

| Part | What it is | In Sema |
|---|---|---|
| **Brain** | The part that thinks | The model is injected: any OpenAI-compatible endpoint or the Anthropic Messages API, with a fallback chain and model roles. No bundled key, no default model. |
| **Hands** (Env) | The part that acts | The execution environment is swappable: `host`, `local-docker`, `e2b`, `k8s`, `ssh`, and `adb` for a real phone. |
| **Session** | The part that remembers | Events, checkpoints, approvals and memory are written to external storage, either plain files or your own SQL database. A process can die and the session stays. |
| **Signal** | The part that governs | Every action passes a gate first, and the gate answers allow, ask or deny. Rules and six permission modes decide. A budget cap is a signal too. |

## Taken apart, it can pause, resume, swap and scale

- **Pause.** A task stops at an approval, at a budget cap or at a checkpoint. Its outcome is recorded as `paused` and carries a resume token. A paused task holds no process.
- **Resume.** Another process, another replica or another machine continues from the same checkpoint. On the service this needs SQL storage.
- **Swap.** Change the model or the execution environment and leave everything else as it is.
- **Scale.** With SQL storage the service replicas hold no state. Run as many as you need, and any replica can take any session.

A task ends in exactly one of four ways: `completed`, `failed`, `blocked` or `paused`.

## Stack upward: four layers of orchestration

When one agent is not enough, add a layer.

1. **Subagents.** Inside one task, hand a piece of work to another agent with a clean context. Its report and its cost come back to the parent. *Shipped.*
2. **Teammates.** Agents with a name and an inbox. They share a task list and message each other. *Shipped.*
3. **Workflows.** A fixed process with a run record. A run that fails partway resumes from where it broke, finished members are not run again, and one spending cap covers the whole tree. *Shipped; resuming works inside the original session.*
4. **Peers.** Agents in other systems or other companies, called over A2A the way you would ask a colleague. *Shipped; accepting inbound A2A is off by default.*

Beside the four layers there is the observer: an agent that does no work, watches a running agent and speaks up when it drifts. It ships in the engine as a library interface.

*In progress:* making a team's run easy to follow, with who is doing what, how far along it is and what it has cost. Resuming a whole multi-agent run after a restart in the middle is not there yet.

## Remember deeper: five layers of memory

1. **Now.** The context window of the current turn. *Shipped.*
2. **This session.** The transcript. It compacts itself before the window fills, so a long task keeps its thread. *Shipped.*
3. **Rules.** Instruction files for the project, for you and for your organization, such as `CLAUDE.md` and `AGENTS.md`. *Shipped.*
4. **Long-term.** A memory engine with scopes and a replaceable backend. The model can search it and write to it. *Shipped.*
5. **Skills.** A way of doing something that worked, saved for reuse. A model can propose a new skill, and it takes effect only after a person approves it. *Shipped; proposals are an engine interface.*

*In progress:* the full set of scopes (organization, personal, project), with a source for every memory and a way to correct or delete it. Syncing memory across devices exists but stays off by default, because it can lose memories in known cases. That limit is on record as `KL0962`.

<a name="packages"></a>

## Packages you can install today

Everything below is on the public npm registry. The version column is read live from npm.

| Package | What it is | License | Version | Status |
|---|---|---|---|---|
| [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) | The terminal: the `sema` command, with an interactive screen, slash commands, permission modes, subagents, background tasks, workflows and plugins | BUSL-1.1 | ![version](https://img.shields.io/npm/v/@sema-agent/cli?label=) | Published |
| [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) | The engine as a library: agent loop, tools, MCP, memory, compaction, checkpoints, multi-agent, workflows and the safety gate | BUSL-1.1 | ![version](https://img.shields.io/npm/v/@sema-agent/core?label=) | Published |
| [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) | The service: the engine behind HTTP and SSE, with stateless replicas, state in external SQL and six execution lanes | BUSL-1.1 | ![version](https://img.shields.io/npm/v/@sema-agent/server?label=) | Published on npm; container images are paused |
| [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) | The TypeScript client for the service, with zero runtime dependencies | BUSL-1.1 | ![version](https://img.shields.io/npm/v/@sema-agent/sdk?label=) | Published |
| [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) | MCP connectors and their launcher. Three connectors so far: [GitHub](https://www.npmjs.com/package/@sema-agent/connector-github), [Gitea](https://www.npmjs.com/package/@sema-agent/connector-gitea) and a [browser](https://www.npmjs.com/package/@sema-agent/connector-browser) | Apache-2.0 | ![version](https://img.shields.io/npm/v/@sema-agent/connectors?label=) | Published |
| [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) | The session runtime shared by the terminal, web and desktop clients | MIT | ![version](https://img.shields.io/npm/v/@sema-agent/client-core?label=) | Published |

The `@sema-agent` scope holds 20 packages in all. The rest are supporting pieces such as schemas, primitives and contracts.

Not on npm:

| Product | What it is | Status |
|---|---|---|
| Admin console | A web console you host yourself: configuration center, fleet orchestration, sign-in and web sessions | Comes with the self-hosted installer; no public demo |
| Self-hosted installer (`sema-up`) | Installs the full stack on one Docker host or on Kubernetes; ships inside the server package | Some container images it depends on are paused, so a from-scratch install does not run end to end today |
| Desktop app | The same session screen as the web client, as a desktop app | **Preview**, no public download |
| Computer use | Lets an agent see the screen, click and type on macOS, Windows and Linux; hosted by the desktop app | **Preview** |

<a name="numbers"></a>

## Numbers anyone can check

Measured on 2026-12-25 from the public npm registry. Days are counted in UTC+8.

| | |
|---:|---|
| **2,324** | versions published under `@sema-agent`, across 20 packages |
| **166** | days from the first publish on 2026-07-13 to the measuring day, both ends counted |
| **118** | days in a row with at least one publish, unbroken on the measuring day |

That is 14 versions a day on average, and 165 of the 166 days saw a publish. The figure counts versions, which is more than the number of release events: several engine packages publish together under one version number, and 390 of the versions are prereleases.

Check one package:

```sh
npm view @sema-agent/core time --json     # every version with its publish time
```

<details>
<summary>Recount all three numbers yourself (Node.js 22 or later, no dependencies)</summary>

```sh
node --input-type=module <<'EOF'
const names = `cli core server sdk client-core settings-schema mods-kernel primitives
  core-stores-sql wiki-gate tool-batch-summaries memory-control-plane-conformance
  connectors connectors-contract connector-github connector-gitea connector-browser
  local-host agent-types registry-core`.split(/\s+/);
const day = (t) => new Date(Date.parse(t) + 8 * 3600e3).toISOString().slice(0, 10); // UTC+8
const days = new Set();
let versions = 0;
for (const name of names) {
  const doc = await (await fetch(`https://registry.npmjs.org/@sema-agent%2f${name}`)).json();
  for (const [key, time] of Object.entries(doc.time)) {
    if (key === 'created' || key === 'modified') continue;
    versions += 1;
    days.add(day(time));
  }
}
const sorted = [...days].sort();
const at = (s) => Date.parse(s) / 864e5;
let streak = 1;
while (days.has(new Date((at(sorted.at(-1)) - streak) * 864e5).toISOString().slice(0, 10))) streak += 1;
console.log({
  packages: names.length,
  versions,
  firstPublish: sorted[0],
  lastPublish: sorted.at(-1),
  daysFromFirstToLast: at(sorted.at(-1)) - at(sorted[0]) + 1,
  daysWithAPublish: days.size,
  currentStreakDays: streak,
});
EOF
```

Run it later than the measuring day and the numbers will be larger.

</details>

## What it cannot do is written down first

Sema ships with its own list of known limits. Each entry says what happens, what triggers it, how to work around it and why it has not been fixed.

```sh
sema known-limits              # the whole list
sema known-limits KL0962       # one entry
sema known-limits --json       # for scripts
```

`KL0962`, for example, is titled "Memory sync can lose memories, so it stays off until you confirm it". On 2026-12-25 the latest build listed 950 entries. Count the ones in yours:

```sh
sema known-limits --json | node -p "JSON.parse(require('fs').readFileSync(0, 'utf8')).count"
```

<a name="license"></a>

## Source-available today, Apache-2.0 on a fixed date

- **Most packages are BUSL-1.1.** The Business Source License is a source-available license. It is not an open-source license, and this project does not call itself open source.
- **Free** for personal, educational, research and other non-commercial use, production included.
- **Commercial production use needs a commercial license.**
- **On 2030-07-13** BUSL-1.1 code converts to Apache-2.0.
- **Connectors are Apache-2.0** and **`@sema-agent/client-core` is MIT** already.

The license file inside each package is the one that applies to it, and `npm view @sema-agent/<name> license` shows which one that is. The [LICENSE](./LICENSE) in this repository is the BUSL-1.1 text for the terminal package.

<!-- TODO(owner): publish a contact address for commercial licensing and replace the sentence below. -->
For a commercial license, open a [question issue](https://github.com/sema-agent/sema/issues/new/choose) and say only that you want to talk about licensing. A contact address will replace this sentence when it is published.

## What is public today, and what is not

Public today:

- The npm packages in the table above. Anyone can install them, read what they contain and run them under the licenses stated.
- This repository: the install scripts, the roadmap and the issue tracker.
- The terminal manual, which ships inside the package and can be read online (see [Docs](#docs)).
- The model catalog data, at [sema-agent/sema-model-catalog](https://github.com/sema-agent/sema-model-catalog).

Not public today:

- The source repositories of the products. They are private.
- Container images for the service. Publishing is paused, and the tags that exist are old.
- The admin console and the web client. There is no public install and no public demo.
- The desktop app and computer use. Both are previews without a public download.
- The docs site. Its address has not been published.

When any of this changes, it will be announced in this repository. No date is given here.

## Take part

- **Report a bug or ask for a feature.** Use the [issue templates](https://github.com/sema-agent/sema/issues/new/choose). Run `sema known-limits` first; the thing you hit may already be on record with a workaround.
- **Write a connector.** Connectors are MCP servers under Apache-2.0. The contract is the [`@sema-agent/connectors-contract`](https://www.npmjs.com/package/@sema-agent/connectors-contract) package.
- **Write a skill.** A skill is a folder in `.sema/skills` that teaches the agent one procedure.
- **Write a plugin or a mod.** Plugins use the `.claude-plugin/plugin.json` layout and install from a marketplace, a Git repository or a folder. Mods are extension packages that subscribe to engine events; the manual page [Mods and extensions](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/mods-and-extensions.md) explains them. A mod runs code, so install only the ones you trust.
- **Try it and tell us.** A short note on what worked, what did not and which model you used is useful. The question template is fine for that.

[CONTRIBUTING.md](./CONTRIBUTING.md) has the details, and [SECURITY.md](./SECURITY.md) says how to report a vulnerability.

<!-- TODO(owner): add the community channel (chat or forum) here once it exists. -->

<a name="docs"></a>

## Docs

<!-- TODO(owner): replace the next sentence with the docs site address once it is published. -->
The docs site address will be posted here when it is published.

Until then, the terminal manual that ships inside `@sema-agent/cli` is readable online:

- [Your first session](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/first-session.md)
- [Approve a tool call](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/approve-a-tool.md)
- [Run sema without the interactive screen](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/run-without-the-screen.md)
- [Connect to your own engine](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/connect-to-your-engine.md)
- [Command-line reference](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/cli-reference.md)
- [Settings reference](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/settings-reference.md)

The same pages are in the `manual/` folder of the installed package. Next: [ROADMAP.md](./ROADMAP.md) for what exists, what is being built and where this is going.

---

*Claude Code is a product of Anthropic. Sema is an independent project and is not affiliated with or endorsed by Anthropic.*
