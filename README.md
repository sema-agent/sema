<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo.svg" alt="Sema" height="56">
</picture>

### Put agent teams to work. You hold the signal.

[![npm version](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![license](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-17191d)](#license)

[Website](https://sema-agent.com/) · [Docs](https://sema-agent.com/docs/) · [Install](#install) · [Products](#products) · [Roadmap](./ROADMAP.md) · [中文](./README.zh-CN.md)

</div>

Sema is an agent system you install on your own machines. Use it in the terminal, run it at scale as a service, or embed it in your own product. You bring the model. You decide what is allowed, what needs your approval and what is denied.

<a name="install"></a>

## Install

macOS and Linux:

```sh
curl -fsSL https://sema-agent.com/install.sh | sh
```

Windows PowerShell:

```powershell
irm https://sema-agent.com/install.ps1 | iex
```

Or with npm, on Node.js 22.19+ (22.x) or 24+:

```sh
npm install -g @sema-agent/cli
```

The script installs into your user folder. It needs no sudo, leaves your system Node.js alone, and downloads a private copy of Node.js if yours is missing or too old. To read the plan first, download the script and run `sh install.sh --dry-run`. The Windows script has not been run on a real Windows machine yet, so preview it with `-DryRun`. Every option is on the [install page](https://sema-agent.com/install/).

## Your first 30 seconds

```sh
cd your-project
sema
```

1. **Connect a model.** The setup wizard asks for an endpoint, an API key and a model ID. Any OpenAI-compatible endpoint works, and so does the Anthropic Messages API.
2. **Trust the folder.** The cursor starts on "No, exit". Move to "Yes, I trust this folder" and press Enter.
3. **Ask for something.** Try "What does this project do?" When Sema needs your approval, it shows you the call and waits.

For scripts and CI, `sema -p "summarize the last commit"` answers once and exits. Coming from Claude Code? `sema config sync` [copies your settings, instructions and skills](https://sema-agent.com/guide/coming-from-claude-code/). Next: the [quickstart](https://sema-agent.com/guide/quickstart/).

<a name="architecture"></a>

## Three parts, each in the cloud on its own

Every agent harness has a Brain, a Context and an Env. Only Sema lets you run each one independently in the cloud. The same three parts fit back on one laptop.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="In the cloud, Brain runs as stateless replicas, Context lives in PostgreSQL or MySQL, and Env is a set of sandboxes on Kubernetes, E2B or SSH. A signal checks every tool call: allow, ask or deny. On one laptop the same parts are a local process, local files and a local workspace." width="100%">
</picture>

| Part | What it does | On a laptop | In the cloud |
|---|---|---|---|
| **Brain** | Runs the agent loop and calls your model | Local process | Stateless replicas; add more as the queue grows |
| **Context** | Holds sessions, checkpoints and memory | Local files | PostgreSQL, or a database that speaks the MySQL protocol |
| **Env** | Runs tools, reads and edits files | Local workspace | Sandboxes on Kubernetes, in E2B or on an SSH host |

**Signal** governs all three. Before a tool acts, your rules and permission mode answer allow, ask or deny. The name Sema comes from σῆμα, the Greek word for signal.

[Follow a tool call through the architecture →](https://sema-agent.com/architecture/)

## What you can do with it

- **Pause and resume.** A task that needs approval or hits its budget stops as `paused` and holds no process while it waits. With SQL storage, any service replica can pick it up from the checkpoint.
- **Run a team.** Hand work to [subagents](https://sema-agent.com/concepts/subagents/) and [named teammates](https://sema-agent.com/concepts/teams/), script it as a [workflow](https://sema-agent.com/concepts/workflows/), or call agents in other systems over [A2A](https://sema-agent.com/concepts/a2a/).
- **Set the rules once.** Write [permission rules](https://sema-agent.com/concepts/permissions/) by tool, command or path, choose from six permission modes, and cap what a run may spend.
- **Swap the model or the environment.** Change one and leave the other alone. Assign different [models](https://sema-agent.com/models/) to different roles.
- **Keep what it learns.** Instruction files, automatic compaction, long-term [memory](https://sema-agent.com/concepts/memory/) and reusable [skills](https://sema-agent.com/concepts/skills/).
- **Extend it.** Add [MCP](https://sema-agent.com/concepts/mcp/) servers, [plugins](https://sema-agent.com/concepts/plugins/), [hooks](https://sema-agent.com/concepts/hooks/) and [mods](https://sema-agent.com/concepts/mods/).

<a name="products"></a>

## Product family

| Product | What it is | Get it | Docs |
|---|---|---|---|
| **Terminal** | The `sema` command: a coding agent in your terminal | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) ![version](https://img.shields.io/npm/v/@sema-agent/cli?label=&color=17191d) | [CLI](https://sema-agent.com/cli/) |
| **Engine** | The agent loop as a library, to embed in your product | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) ![version](https://img.shields.io/npm/v/@sema-agent/core?label=&color=17191d) | [Engine](https://sema-agent.com/engine/) |
| **Service** | The engine over HTTP and SSE, for teams and business systems | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) ![version](https://img.shields.io/npm/v/@sema-agent/server?label=&color=17191d) | [Service](https://sema-agent.com/service/) · [Deploy](https://sema-agent.com/deploy/) |
| **SDK** | A TypeScript client for the service, zero runtime dependencies | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) ![version](https://img.shields.io/npm/v/@sema-agent/sdk?label=&color=17191d) | [SDK](https://sema-agent.com/sdk/) |
| **Connectors** | GitHub, Gitea and a browser as agent tools, over MCP | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) ![version](https://img.shields.io/npm/v/@sema-agent/connectors?label=&color=17191d) | [Connectors](https://sema-agent.com/connectors/) |
| **Session runtime** | The session logic shared by every Sema client; build your own UI on it | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) ![version](https://img.shields.io/npm/v/@sema-agent/client-core?label=&color=17191d) | [Runtime](https://sema-agent.com/runtime/) |
| **Admin console** | Models, policies, members, release approval and web sessions for your organization | Self-hosted, with the service | [Console](https://sema-agent.com/console/) |
| **Desktop app** | Sema in a window, with its own local engine | Preview, no public download yet | [Desktop](https://sema-agent.com/apps/desktop/) |
| **Computer use** | Lets an agent see the screen, click and type | Preview, inside the desktop app | [Computer use](https://sema-agent.com/apps/computer-use/) |
| **Web search** | Search from a session with Brave, Tavily or your own SearXNG | In the terminal, `/websearch`. Aggregated search across sources is [planned](./ROADMAP.md#web-search) | [Web search](https://sema-agent.com/cli/web-search/) |

<details>
<summary><b>All npm packages</b></summary>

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
| [`@sema-agent/registry-core`](https://sema-agent.com/packages/registry-core/) | Deprecated; use `settings-schema` | BUSL-1.1 |

</details>

## Documentation

| I want to | Start here |
|---|---|
| Use Sema in my terminal | [Quickstart](https://sema-agent.com/guide/quickstart/) · [CLI docs](https://sema-agent.com/cli/) |
| Understand how it works | [Architecture](https://sema-agent.com/architecture/) · [Concepts](https://sema-agent.com/concepts/) |
| Build on it | [Engine](https://sema-agent.com/engine/) · [SDK](https://sema-agent.com/sdk/) · [Session runtime](https://sema-agent.com/runtime/) |
| Run it for a team | [Deployment](https://sema-agent.com/deploy/) · [Enterprise](https://sema-agent.com/enterprise/) |
| Find a feature across products | [Docs matrix](https://sema-agent.com/docs/) |

## Roadmap

In progress: clearer views of a running agent team, wider compatibility with Claude Code plugins, and separate memory for you, your project and your organization. The [roadmap](./ROADMAP.md) goes product by product, with a status for each item.

## How it is built

Agent teams write, test and review the code under human direction, orchestrated by Claude Fable. The team estimates the work uses more than 1 trillion tokens a month, and the process moves with each new model and the latest research. [See the numbers and how they are counted](https://sema-agent.com/numbers/).

## Take part

- [Report a bug, request a feature or ask a question](https://github.com/sema-agent/sema/issues/new/choose).
- Build a [connector](https://sema-agent.com/connectors/build-a-connector/), a [skill](https://sema-agent.com/concepts/skills/) or a [plugin](https://sema-agent.com/concepts/plugins/) and tell us about it.
- Read [CONTRIBUTING](./CONTRIBUTING.md) before you open a pull request, and our [code of conduct](./CODE_OF_CONDUCT.md).
- Report vulnerabilities privately, as described in [SECURITY](./SECURITY.md).

<!-- TODO(maintainers): add the community channel (chat or forum) here once it exists. -->

<a name="license"></a>

## License

Sema is source-available. Most packages use the Business Source License 1.1: free for personal, educational, research and other non-commercial use, including production. Commercial production use needs a commercial license. On 2030-07-13 the code converts to Apache-2.0.

`@sema-agent/client-core` and `@sema-agent/agent-types` are MIT, and the connectors are Apache-2.0. The license file inside each package is the one that applies. The [LICENSE](./LICENSE) in this repository is the text for the terminal package.

<!-- TODO(maintainers): publish a contact address for commercial licensing and replace the sentence below. -->
To discuss a commercial license, open a [question](https://github.com/sema-agent/sema/issues/new/choose) that says so and leave out any confidential details.

---

<sub>Claude Code and Claude Fable are products of Anthropic. Sema is an independent project and is not affiliated with or endorsed by Anthropic.</sub>
