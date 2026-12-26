<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo.svg" alt="Sema Agent" width="329" height="48">
  </picture>
</h1>

### Put agent teams to work. You hold the signal.

[![npm version](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![license](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-17191d)](#license)

[Website](https://sema-agent.com/) · [Docs](https://sema-agent.com/docs/) · [Install](#install) · [Extend](#extend) · [Products](#products) · [Roadmap](./ROADMAP.md) · [中文](./README.zh-CN.md)

</div>

Sema Agent is an agent system you install on your own machines. Use it in the terminal, run it at scale as a service, or embed it in your own product. You bring the model. You decide what is allowed, what needs your approval and what is denied.

This repository holds the install scripts, the roadmap and the issue tracker, and links to everything else. To change a product's source, go to its own repository, such as [sema-cli](https://github.com/sema-agent/sema-cli) for the terminal or [sema-core](https://github.com/sema-agent/sema-core) for the engine. All of them are under [Related repositories](#related-repositories).

<a name="install"></a>

## Install

This installs the terminal program, the `sema` command. You also need access to a model: an API key from a provider, or the address of a company gateway or a local server such as Ollama. Sema ships with no key and no default model.

macOS and Linux:

```sh
curl -fsSL https://sema-agent.com/install.sh | sh
```

Windows PowerShell. This script has not been run on a real Windows machine yet, so preview it first, or use npm:

```powershell
& ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -DryRun   # print the plan only
irm https://sema-agent.com/install.ps1 | iex
```

Or with npm, on Node.js 22.19+ (22.x) or 24+:

```sh
npm install -g @sema-agent/cli
```

The scripts install into your user folder. They need no sudo, leave your system Node.js alone, and download a private copy of Node.js if yours is missing or too old. On macOS and Linux, `curl -fsSL https://sema-agent.com/install.sh | sh -s -- --dry-run` prints the plan and changes nothing. If the script says its folder isn't on your `PATH`, add the line it prints and open a new terminal.

To check the installation, run `sema --version`. Every option is on the [install page](https://sema-agent.com/install/).

## Your first 30 seconds

```sh
sema onboard        # set up once: connect a model
cd your-project
sema                # start working
```

Run these one at a time, and replace `your-project` with a folder of your own.

1. **Set up with `sema onboard`.** The [setup wizard](https://sema-agent.com/cli/setup-wizard/) connects your model. Pick a provider, paste its API key and select a model, or enter any OpenAI-compatible or Anthropic Messages API endpoint. `✓ ok` means the model answered. You can press Enter through the other steps. The wizard ends by starting Sema in the current folder; if that isn't your project, choose "No, exit" and carry on with the next command.
2. **Trust the folder.** The cursor starts on "No, exit". Move to "Yes, I trust this folder" and press Enter.
3. **Ask for something.** Try "What does this project do?" Sema reads the files it needs and answers. Type `/exit` to leave, and run `sema -c` later to continue.

By default, a classifier model screens the actions that would need your approval. It lets safe ones run, blocks dangerous ones, and passes the rest to you. To answer every approval yourself, start with `sema --permission-mode default`. If something doesn't work, run `sema doctor`.

For scripts and automated builds (CI), `sema -p "summarize the last commit"` answers once and exits. Coming from Claude Code? `sema config sync` [copies your settings, instructions and skills](https://sema-agent.com/cli/migrate-from-claude-code/). To change models later, run `sema model`. For everything else, run `sema config`. Next: the [quickstart](https://sema-agent.com/cli/quickstart/).

<a name="architecture"></a>

## Three parts, each in the cloud on its own

Every agent harness, the software that turns a model into a working agent, has a Brain, a Context and an Env (environment). Sema lets you run each one independently in the cloud. The same three parts fit back on one laptop.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="In the cloud, Brain runs as stateless replicas, Context lives in PostgreSQL or MySQL, and Env is a set of sandboxes on Kubernetes, E2B or SSH. A signal checks every tool call: allow, ask or deny. On one laptop the same parts are a local process, local files and a local workspace." width="100%">
</picture>

| Part | What it does | On a laptop | In the cloud |
|---|---|---|---|
| **Brain** | Runs the agent loop: calls your model, runs the tools it asks for, and repeats | Local process | Stateless replicas; add more as the queue grows |
| **Context** | Holds sessions, memory, and the checkpoints a paused task resumes from | Local files | PostgreSQL, or a database that speaks the MySQL protocol |
| **Env** | Runs tools, reads and edits files | Local workspace | Sandboxes on Kubernetes, in E2B (a hosted sandbox service) or on an SSH host |

**Signal** governs all three. Before a tool acts, Signal checks the call against your rules and permission mode. The result is one of three: allow it, ask you, or deny it. The Sema in Sema Agent comes from σῆμα, the Greek word for signal.

[Follow a tool call through the architecture →](https://sema-agent.com/architecture/)

## What you can do with it

- **Pause and resume.** A task that needs approval stops as `paused`, and nothing has to keep running while it waits. You can have a task pause at its [budget](https://sema-agent.com/concepts/budgets/) too, instead of failing. When the service stores its state in a SQL database, any replica can resume the task.
- **Run a team.** Hand a job to a [subagent](https://sema-agent.com/concepts/subagents/), let [named teammates](https://sema-agent.com/concepts/teams/) message each other, script the steps as a [workflow](https://sema-agent.com/concepts/workflows/), or call agents in other systems over [A2A](https://sema-agent.com/concepts/a2a/) (Agent2Agent). In the terminal, workflows and A2A are in preview.
- **Set the rules once.** Write [permission rules](https://sema-agent.com/concepts/permissions/) by tool, command or path, choose from six [permission modes](https://sema-agent.com/cli/permission-modes/), and cap what a run may spend in money or tokens.
- **Swap the model or the environment.** Change one and leave the other alone. Assign different [models](https://sema-agent.com/models/) to different roles.
- **Keep what it learns.** Instruction files, automatic compaction of long conversations, long-term [memory](https://sema-agent.com/concepts/memory/) and reusable [skills](https://sema-agent.com/concepts/skills/).

<a name="extend"></a>

## Extend it

Mods change how a task runs. Assembly code, a program you write around the engine, swaps the parts it runs on. Protocols and APIs connect Sema to the systems you already have. There are [837 extension points](https://sema-agent.com/extend/overview/) today, counting shipped and preview. Start at the lowest step that does the job:

| Step | How you change it | For example | Do you write code? |
|---|---|---|---|
| 1 | **Configuration and files** | Instructions, [skills](https://sema-agent.com/concepts/skills/), custom commands, permission rules | No |
| 2 | **Protocols and APIs** | [MCP](https://sema-agent.com/concepts/mcp/) (Model Context Protocol) servers, A2A, [hooks](https://sema-agent.com/concepts/hooks/), the HTTP API, the SDK | Yes, in any language; the SDK is TypeScript |
| 3 | **Mods and plugins** | [Mods](https://sema-agent.com/concepts/mods/) that rewrite tool inputs or add terminal panels, [plugins](https://sema-agent.com/concepts/plugins/) that package skills | JavaScript for mods, optional for plugins |
| 4 | **Assembly code** | Your own model adapter, tools, storage or sandbox, with the engine as a library | Yes, in TypeScript |
| 5 | **Source changes** | The few things with no extension point, such as rebranding the official interfaces | Yes |

- **Mods alone are not full customization.** They can't register tools or models, or swap storage and sandboxes. Add a model in your configuration (step 1) and tools over MCP (step 2). To swap storage or sandboxes, write assembly code (step 4).
- **You can build your own admin console or client** on the public APIs. Sema currently offers no compatibility guarantee for third-party implementations, so pin versions and test before you change them.
- **Chat apps and office approval (OA) systems need a small bridge that you write.** There is no ready-made adapter today.

You can ship your own changes on the first four steps without waiting for a Sema release. [See the extension map →](https://sema-agent.com/extend/)

<a name="products"></a>

## Product family

| Product | What it is | Status | Get it | Docs |
|---|---|---|---|---|
| **Terminal** | The `sema` command: a coding agent in your terminal | Stable | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) ![version](https://img.shields.io/npm/v/@sema-agent/cli?label=&color=17191d) | [CLI](https://sema-agent.com/cli/) |
| **Desktop** | Sema in a window, with its own local engine | Preview | No public download yet | [Desktop](https://sema-agent.com/apps/desktop/) |
| **Admin console** | Team access, models, policies and engines in one place | Stable | Self-hosted; [build the image](https://sema-agent.com/console/build-from-source/) | [Console](https://sema-agent.com/console/) |
| **Engine** | The agent loop as a library, to embed in your own process | Stable | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) ![version](https://img.shields.io/npm/v/@sema-agent/core?label=&color=17191d) | [Engine](https://sema-agent.com/engine/) |
| **Service** | The engine over HTTP and server-sent events (SSE), in stateless replicas | Stable | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) ![version](https://img.shields.io/npm/v/@sema-agent/server?label=&color=17191d) | [Service](https://sema-agent.com/service/) |
| **SDK** | A TypeScript client for the service, zero runtime dependencies | Stable | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) ![version](https://img.shields.io/npm/v/@sema-agent/sdk?label=&color=17191d) | [SDK](https://sema-agent.com/sdk/) |
| **Session runtime** | The session logic shared by Sema clients: transcripts and live approval cards | Stable | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) ![version](https://img.shields.io/npm/v/@sema-agent/client-core?label=&color=17191d) | [Runtime](https://sema-agent.com/runtime/) |
| **Connectors** | GitHub, Gitea and a browser as agent tools, over MCP | Stable | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) ![version](https://img.shields.io/npm/v/@sema-agent/connectors?label=&color=17191d) | [Connectors](https://sema-agent.com/connectors/) |
| **Computer use** | Lets an agent click and type in desktop apps | Preview | Inside the desktop app | [Computer use](https://sema-agent.com/apps/computer-use/) |
| **Web search** | The `WebSearch` tool, with the search service you choose | Stable | In the terminal, `/websearch` | [Web search](https://sema-agent.com/cli/web-search/) |
| **Web client** | Follow a session and answer approval requests in a browser | Preview | Not publicly distributed yet | [Web client](https://sema-agent.com/apps/web-client/) |
| **Installer** | `sema-up` plans and runs a single-host or cluster deployment | Stable | Included in `@sema-agent/server` | [Deploy](https://sema-agent.com/deploy/) |

**Web search today.** `WebSearch` uses one backend at a time: Brave, Tavily or your own SearXNG (result quality varies, so we don't recommend it). You can also point it at a gateway that speaks the Brave API. **Coming soon:** Sema's own aggregated search service, built on the open-source aggregator Nólë. It tries several sources in turn and switches to the next one when a source returns nothing. See the [roadmap](./ROADMAP.md#connectors).

<details>
<summary><b>npm packages</b></summary>

<br>

Each name links to its docs page. The [package index](https://sema-agent.com/packages/) lists versions, Node.js requirements and dependencies.

| Package | Use it to | License |
|---|---|---|
| [`@sema-agent/cli`](https://sema-agent.com/packages/cli/) | Run `sema` in your terminal | BUSL-1.1 |
| [`@sema-agent/core`](https://sema-agent.com/packages/core/) | Embed the engine in a Node.js program | BUSL-1.1 |
| [`@sema-agent/server`](https://sema-agent.com/packages/server/) | Run the engine as an HTTP and SSE service | BUSL-1.1 |
| [`@sema-agent/sdk`](https://sema-agent.com/packages/sdk/) | Call the service from TypeScript | BUSL-1.1 |
| [`@sema-agent/client-core`](https://sema-agent.com/packages/client-core/) | Build a session UI | MIT |
| [`@sema-agent/local-host`](https://sema-agent.com/packages/local-host/) | Share local folders, locks and engine discovery between clients | BUSL-1.1 |
| [`@sema-agent/connectors`](https://sema-agent.com/packages/connectors/) | Launch connectors | Apache-2.0 |
| [`@sema-agent/connector-github`](https://sema-agent.com/packages/connector-github/) | Connect GitHub or GitHub Enterprise Server | Apache-2.0 |
| [`@sema-agent/connector-gitea`](https://sema-agent.com/packages/connector-gitea/) | Connect Gitea | Apache-2.0 |
| [`@sema-agent/connector-browser`](https://sema-agent.com/packages/connector-browser/) | Give an agent an isolated headless browser | Apache-2.0 |
| [`@sema-agent/connectors-contract`](https://sema-agent.com/packages/connectors-contract/) | Write a connector against typed schemas | Apache-2.0 |
| [`@sema-agent/core-stores-sql`](https://sema-agent.com/packages/core-stores-sql/) | Store engine state in PostgreSQL or MySQL | BUSL-1.1 |
| [`@sema-agent/tool-batch-summaries`](https://sema-agent.com/packages/tool-batch-summaries/) | Summarize each batch of tool calls in a sentence | BUSL-1.1 |
| [`@sema-agent/memory-control-plane-conformance`](https://sema-agent.com/packages/memory-control-plane-conformance/) | Test a memory store you wrote | BUSL-1.1 |
| [`@sema-agent/settings-schema`](https://sema-agent.com/packages/settings-schema/) | Validate configuration files | BUSL-1.1 |
| [`@sema-agent/primitives`](https://sema-agent.com/packages/primitives/) | Detect and redact secrets, check tool names | BUSL-1.1 |
| [`@sema-agent/mods-kernel`](https://sema-agent.com/packages/mods-kernel/) | Look up mod events and registration rules | BUSL-1.1 |
| [`@sema-agent/agent-types`](https://sema-agent.com/packages/agent-types/) | Use agent SDK types without a runtime | MIT |
| [`@sema-agent/wiki-gate`](https://sema-agent.com/packages/wiki-gate/) | Check that docs still match the source they cite | BUSL-1.1 |

</details>

## Related repositories

Each product is developed in its own repository. This one, `sema`, is the front door.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/brand/map-dark.svg">
  <img src="assets/brand/map-light.svg" alt="System map of the 15 repositories besides this one. Clients: sema-cli, sema-client-core, sema-web-client and sema-desktop. Signal: sema-web-admin. Brain: sema-core and sema-server. Context: its stores ship in sema-core. Env: sema-connectors, sema-computer-use and the planned sema-websearch. Tools: sema-sdk, sema-settings-schema, sema-deploy, sema-model-catalog and sema-test." width="100%">
</picture>

| Repository | Purpose | Distribution | Status |
| --- | --- | --- | --- |
| **[sema](https://github.com/sema-agent/sema)** | **Install Sema Agent on your own machines and run it in a terminal, as a service or inside your product.** | **Install scripts** | **Stable** |
| [sema-cli](https://github.com/sema-agent/sema-cli) | Run a coding agent in your terminal and approve what it does. | `@sema-agent/cli` + 2 more | Stable |
| [sema-core](https://github.com/sema-agent/sema-core) | Embed the agent loop in a TypeScript application and supply your own model, storage and tools. | `@sema-agent/core` + 6 more | Stable |
| [sema-server](https://github.com/sema-agent/sema-server) | Run the engine as an HTTP service with streaming events and external session storage. | `@sema-agent/server` | Stable |
| [sema-sdk](https://github.com/sema-agent/sema-sdk) | Call the service from a TypeScript backend, stream events and respond to approval requests. | `@sema-agent/sdk` | Stable |
| [sema-client-core](https://github.com/sema-agent/sema-client-core) | Build a session interface: turn service events into messages, approval cards and UI updates. | `@sema-agent/client-core` | Stable |
| [sema-settings-schema](https://github.com/sema-agent/sema-settings-schema) | Validate configuration files with the same rules as the terminal, service and admin console. | `@sema-agent/settings-schema` | Stable |
| [sema-connectors](https://github.com/sema-agent/sema-connectors) | Give agents tools for GitHub, Gitea and an isolated browser through the Model Context Protocol. | `@sema-agent/connectors` + 4 more | Stable |
| [sema-deploy](https://github.com/sema-agent/sema-deploy) | Standalone deployment scripts, in transition. To install today, use the installer in the server package. | Standalone scripts | Preview |
| [sema-web-admin](https://github.com/sema-agent/sema-web-admin) | Manage a team's models, policies, members and engines in a self-hosted web console. | Container image (no public registry) | Stable |
| [sema-web-client](https://github.com/sema-agent/sema-web-client) | Start tasks, follow a session and answer approval requests in a browser. | Web app (no public build) | Preview |
| [sema-desktop](https://github.com/sema-agent/sema-desktop) | Give an agent work in a macOS or Windows app that includes its own local engine. | Desktop app (no public download) | Preview |
| [sema-computer-use](https://github.com/sema-agent/sema-computer-use) | Let an agent read windows, click and type in desktop apps. | Bundled with Desktop | Preview |
| [sema-model-catalog](https://github.com/sema-agent/sema-model-catalog) | Look up model endpoints, protocols and context limits in one JSON file. | `dist/catalog.json` | Stable |
| [sema-test](https://github.com/sema-agent/sema-test) | Check the published packages with independent black-box tests and benchmarks. | Evaluation reports | Preview |
| [sema-websearch](https://github.com/sema-agent/sema-websearch) | A planned self-hosted service that puts several web search sources behind one address. | None yet | Coming soon |

## Documentation

The docs are a matrix: 61 feature modules down the side, one column per product. Pick a feature to see how each product handles it, or start from a section.

| I want to | Start here |
|---|---|
| Use Sema in my terminal | [Quickstart](https://sema-agent.com/cli/quickstart/) · [CLI docs](https://sema-agent.com/cli/) |
| Use the desktop app or a browser | [Web and desktop](https://sema-agent.com/apps/) |
| Understand how it works | [Architecture](https://sema-agent.com/architecture/) · [Concepts](https://sema-agent.com/concepts/) |
| Build on it | [Engine](https://sema-agent.com/engine/) · [Service](https://sema-agent.com/service/) · [SDK](https://sema-agent.com/sdk/) · [Session runtime](https://sema-agent.com/runtime/) |
| Connect models and tools | [Model catalog](https://sema-agent.com/models/) · [Connectors](https://sema-agent.com/connectors/) |
| Run it for a team | [Deploy and operate](https://sema-agent.com/deploy/) · [Admin console](https://sema-agent.com/console/) · [Enterprise](https://sema-agent.com/enterprise/) |
| Find a feature across products | [Docs matrix](https://sema-agent.com/docs/) |

Topics that span products: [Extend and customize](https://sema-agent.com/extend/overview/) · [Security, privacy and compliance](https://sema-agent.com/security/) · [Multi-agent and automation](https://sema-agent.com/multi-agent/) · [Approvals and human takeover](https://sema-agent.com/human-in-the-loop/) · [Reliability and long-running work](https://sema-agent.com/reliability/) · [Topic guides](https://sema-agent.com/guides/)

## Roadmap

In progress: starting the built-in workflows from the terminal's `/` menu, Claude Code community plugins that bring their own interface, one set of connectors for a whole team, and the aggregated search service. The [roadmap](./ROADMAP.md) goes product by product, with a status for each item.

## How the team builds it

Agent teams write, test and review the code under human direction, orchestrated by Claude Fable. The team estimates the work uses more than 1 trillion tokens a month, and the process moves with each new model and the latest research. [See the numbers and how they are counted](https://sema-agent.com/numbers/).

## Change this repository

There are no dependencies to install and nothing to build. `install.sh` is POSIX `sh`, `install.ps1` is PowerShell, and the website serves these same two files. To check a change to `install.sh`:

```sh
git clone https://github.com/sema-agent/sema.git && cd sema
sh -n install.sh              # check the syntax
sh install.sh --dry-run       # print the plan, change nothing
SEMA_INSTALL_ROOT="$HOME/sema-test" sh install.sh --no-onboard   # really install, into a separate folder
```

The last command works when it prints `Sema Agent is installed.` Delete `~/sema-test` when you're done. There is no automated test suite. The rules for both scripts are in [CONTRIBUTING](./CONTRIBUTING.md).

## Take part

- [Report a bug, request a feature or ask a question](https://github.com/sema-agent/sema/issues/new/choose).
- Build a [connector](https://sema-agent.com/connectors/build-a-connector/), a [skill](https://sema-agent.com/concepts/skills/) or a [plugin](https://sema-agent.com/concepts/plugins/) and tell us about it.
- Read [CONTRIBUTING](./CONTRIBUTING.md) before you open a pull request, and our [code of conduct](./CODE_OF_CONDUCT.md).
- Found a vulnerability? Read [SECURITY](./SECURITY.md) first, and keep the details out of public issues.

<a name="license"></a>

## License

Sema Agent is source-available. Most packages use the Business Source License 1.1: free for personal, educational, research and other non-commercial use, including production. Commercial production use needs a commercial license. On 2030-07-13 the code converts to Apache-2.0.

`@sema-agent/client-core` and `@sema-agent/agent-types` are MIT, and the connectors are Apache-2.0. The license file inside each package is the one that applies. The [LICENSE](./LICENSE) in this repository is the text for the terminal package.

To discuss a commercial license, open a [question](https://github.com/sema-agent/sema/issues/new/choose) that says so and leave out any confidential details.

---

<sub>Claude Code and Claude Fable are products of Anthropic. Sema Agent is an independent project and is not affiliated with or endorsed by Anthropic.</sub>
