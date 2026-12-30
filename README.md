<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo.svg" alt="Sema Agent" width="329" height="48">
  </picture>
</h1>

### You have the models. You’re missing the OS.

[npm package](https://www.npmjs.com/package/@sema-agent/cli) · [Node.js 22.19+ (22.x) or 24+](#install) · [BUSL-1.1, source available](#license)

[Website](https://sema-agent.com/) · [Docs](https://sema-agent.com/docs/) · [Install](#install) · [Extend](#extend) · [Products](#products) · [Repositories](#related-repositories) · [Roadmap](./ROADMAP.md) · [中文](./README.zh-CN.md)

</div>

Sema Agent is a complete agent system that runs on your own machines: the Claude Code feel, any model, and a team of agents one person can run. Use it in the terminal, run it as a service, or embed it in your own product.

- **Just as capable. You set the bill.** Same model, same public test set: [level with Claude Code](https://sema-agent.com/numbers/#bench). You pick the model. Give it a price, and you [cap what each run can spend](https://sema-agent.com/cli/costs/).
- **Accounts get banned. The work goes on.** Throttled, failing or retired? A [fallback chain](https://sema-agent.com/models/fallback-and-roles/) moves to the next model for you. Account banned? Type `/model`, pick another, and carry on in the same session.
- **Nothing to relearn.** Quit `claude`, type `sema`. CLAUDE.md, rules, skills, commands, subagents and MCP load as they are. [One command](https://sema-agent.com/cli/migrate-from-claude-code/) syncs permissions, hooks and keybindings. Run it again with `--project` for the copy in your repo.
- **Stop it tonight. Pick it up tomorrow.** An approval can wait all night. Put a SQL database behind the service, and [any of your servers](https://sema-agent.com/service/scaling/) carries on from the step where the task stopped.
- **No telemetry. And no switch to turn it on.** Every request it can make is [listed on one page](https://sema-agent.com/security/data-flow/overview/).

Brain and hands apart, full orchestration, and the Claude Code feel intact. [Three things, seven products, and one does all three](https://sema-agent.com/compare/#arena).

This repository holds the install scripts, the roadmap and the issue tracker. The products' Git repositories aren't public yet. What you can read today is the npm packages, and [the engine is the one to start with](#related-repositories).

<a name="install"></a>

## Install

This installs the terminal program, the `sema` command. You also need access to a model: an API key from a provider, or the address of a company gateway or a local server such as Ollama. Sema ships with no key and no default model.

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

The scripts install into your user folder. They need no sudo, leave your system Node.js alone, and download a private copy of Node.js if yours is missing or too old. They don't edit your `PATH`. If Sema's folder isn't on it, the script tells you what to add; to have the script add it, use `--modify-path`, or `-ModifyPath` on Windows.

To see the plan first, on macOS or Linux. It writes no files and installs nothing; it only asks the npm registry for the version:

```sh
curl -fsSL https://sema-agent.com/install.sh | sh -s -- --dry-run
```

And on Windows:

```powershell
& ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -DryRun
```

**Tested on** macOS (Apple silicon), Windows 11 (x64, Windows PowerShell 5.1) and Debian 13, with full installs. The scripts are also written for Intel Macs, Windows on ARM, PowerShell 7 and other glibc-based Linux distributions, where we have not run a full install. On Windows, Sema needs [Git for Windows](https://git-scm.com/downloads/win) to run commands. Without it, Sema still chats, and reads and writes files.

To check the installation, run `sema --version`. Every option is on the [install page](https://sema-agent.com/install/).

## Your first 30 seconds

If the installer already started `sema onboard` for you, finish the wizard and skip the first line. `sema onboard` connects a model, and you do it only once. The other two start Sema in your project. Run them one at a time, and replace `your-project` with a folder of your own:

```sh
sema onboard
cd your-project
sema
```

1. **Set up with `sema onboard`.** The [setup wizard](https://sema-agent.com/cli/setup-wizard/) connects your model. Pick a provider, paste its API key and select a model, or enter any OpenAI-compatible or Anthropic Messages API endpoint. `✓ ok` means the model answered. You can press Enter through the other steps. The wizard ends by starting Sema in the current folder; if that isn't your project, choose "No, exit" and carry on with the next command.
2. **Trust the folder.** The cursor starts on "No, exit". Move to "Yes, I trust this folder" and press Enter.
3. **Ask for something.** Try "What does this project do?" Sema reads the files it needs and answers. Type `/exit` to leave, and run `sema -c` later to continue.

By default, a classifier model screens the actions that would need your approval. It lets the ones it judges safe run, blocks the ones it judges dangerous, and passes the rest to you. It can get one wrong. To answer every approval yourself, start with `sema --permission-mode default`. If something doesn't work, run `sema doctor`.

For scripts and automated builds (CI), `sema -p "summarize the last commit"` answers once and exits. Coming from Claude Code? `sema config sync` [copies your settings, instructions and skills](https://sema-agent.com/cli/migrate-from-claude-code/). To change models later, run `sema model`. For everything else, run `sema config`. Next: the [quickstart](https://sema-agent.com/cli/quickstart/).

<a name="architecture"></a>

## Brain and hands apart, the session in between

Most agents tie the model, the session and the machine doing the work into one process. Change any one of them and you start over. Sema splits them into three: Brain, Context and Env (environment). Swap the model or the hands whenever you like. The brain and the session stay with you. Each part can run in the cloud on its own, and all three fit back on one laptop.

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

- **Pause and resume.** A task that needs your approval or an answer from you stops as `paused`. You can have a task pause at its [budget](https://sema-agent.com/concepts/budgets/) too, instead of failing. When the service stores its state in a SQL database, another server can carry on from the step where the task stopped.
- **Run a team.** Hand a job to a [subagent](https://sema-agent.com/concepts/subagents/), let [named teammates](https://sema-agent.com/concepts/teams/) message each other, script the steps as a [workflow](https://sema-agent.com/concepts/workflows/), or call agents in other systems over [A2A](https://sema-agent.com/concepts/a2a/) (Agent2Agent). In the terminal, workflows and A2A are in preview.
- **Set the rules once.** Write [permission rules](https://sema-agent.com/concepts/permissions/) by tool, command or path, choose from six [permission modes](https://sema-agent.com/cli/permission-modes/), and cap what a run may spend in money or tokens.
- **Swap the model or the environment.** Change one and leave the other alone. Assign different [models](https://sema-agent.com/models/) to different roles.
- **Keep what it learns.** Instruction files, automatic compaction of long conversations, long-term [memory](https://sema-agent.com/concepts/memory/) and reusable [skills](https://sema-agent.com/concepts/skills/).

<a name="extend"></a>

## Extend it

Mods change how a task runs. Assembly code, a program you write around the engine, swaps the parts it runs on. Protocols and APIs connect Sema to the systems you already have. There are [845 extension points](https://sema-agent.com/extend/overview/) today, counting shipped and preview. Start at the lowest step that does the job:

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
| **Terminal** | The `sema` command: a coding agent in your terminal | Stable | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) | [CLI](https://sema-agent.com/cli/) |
| **Desktop** | Sema in a window, with its own local engine | Preview | No public download yet | [Desktop](https://sema-agent.com/apps/desktop/) |
| **Admin console** | Team access, models, policies and engines in one place | Stable | Self-hosted; no public image yet | [Console](https://sema-agent.com/console/) |
| **Engine** | The agent loop as a library, to embed in your own process | Stable | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) | [Engine](https://sema-agent.com/engine/) |
| **Service** | The engine over HTTP and server-sent events (SSE), in stateless replicas | Stable | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) | [Service](https://sema-agent.com/service/) |
| **SDK** | A TypeScript client for the service, zero runtime dependencies | Stable | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) | [SDK](https://sema-agent.com/sdk/) |
| **Session runtime** | The session logic shared by Sema clients: transcripts and live approval cards | Beta | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) | [Runtime](https://sema-agent.com/runtime/) |
| **Connectors** | GitHub, Gitea and a browser as agent tools, over MCP | Stable | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) | [Connectors](https://sema-agent.com/connectors/) |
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

Topics that span products: [Orchestration](https://sema-agent.com/orchestration/) · [Enterprise administration](https://sema-agent.com/enterprise/overview/) · [Extend and customize](https://sema-agent.com/extend/overview/) · [Security, privacy and compliance](https://sema-agent.com/security/) · [Multi-agent and automation](https://sema-agent.com/multi-agent/) · [Approvals and human takeover](https://sema-agent.com/human-in-the-loop/) · [Reliability and long-running work](https://sema-agent.com/reliability/) · [Topic guides](https://sema-agent.com/guides/)

## Roadmap

In progress: starting the built-in workflows from the terminal's `/` menu, Claude Code community plugins that bring their own interface, one set of connectors for a whole team, and the aggregated search service. The [roadmap](./ROADMAP.md) goes product by product, with a status for each item.

## How the team builds it

Frontier models built this system: Claude Fable coordinated and designed, Claude Opus did the work, and Codex and Gemini reviewed it from outside. We set the direction, write the tasks and the rules, and approve the key steps. At peak, more than 500 agents were at work at once, by the team's own count. The team estimates the work uses more than 1 trillion tokens a month, and the process moves with each new model and the latest research. [See the numbers and how they are counted](https://sema-agent.com/numbers/).

## Change this repository

There are no dependencies to install and nothing to build. `install.sh` is POSIX `sh`, `install.ps1` is PowerShell, and the website serves these same two files. To check a change to `install.sh`:

```sh
git clone https://github.com/sema-agent/sema.git && cd sema
sh -n install.sh
sh install.sh --dry-run
```

`sh -n` checks the syntax, and `--dry-run` prints the plan and changes nothing. Then really install, into a separate folder:

```sh
SEMA_INSTALL_ROOT="$HOME/sema-test" sh install.sh --no-onboard
```

The last command works when it exits cleanly and `"$HOME/sema-test/bin/sema" --version` prints a version. The success line follows your terminal’s language. Delete `~/sema-test` when you're done. There is no automated test suite. The rules for both scripts are in [CONTRIBUTING](./CONTRIBUTING.md).

## Related repositories

Each product is developed in its own Git repository. This one, `sema`, is the front door and the only one that is public today, so the other names below aren't links.

What you can read today is the npm packages. Start with the engine, `@sema-agent/core`: it isn't minified, and each file does one thing. Download it, unpack it and read:

```sh
npm pack @sema-agent/core
tar -xzf sema-agent-core-*.tgz
```

The files land in a folder named `package`.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/brand/map-dark.svg">
  <img src="assets/brand/map-light.svg" alt="System map of the 15 product repositories, which are not public yet. Clients: sema-cli, sema-client-core, sema-web-client and sema-desktop. Signal: sema-web-admin. Brain: sema-core and sema-server. Context: its stores ship in sema-core. Env: sema-connectors, sema-computer-use and the planned sema-websearch. Tools: sema-sdk, sema-settings-schema, sema-deploy, sema-model-catalog and sema-test." width="100%">
</picture>

**Reading the map:** a request comes in from Clients and passes Signal, which allows it, asks you or denies it. Brain plans, reads and writes sessions and memory in Context, and acts through Env. The repositories under Tools serve every layer.

<!-- repos-table:start -->

| Repository | Purpose | How to get it | Status |
| --- | --- | --- | --- |
| **[sema](https://github.com/sema-agent/sema)** | **The front door to Sema Agent: its install scripts, roadmap and issue tracker.** | **You are here** | **Stable** |
| sema-cli | The `sema` command: a coding agent in your terminal that reads code, edits files and runs commands, within rules you set. | `@sema-agent/cli` and its [companion packages](https://sema-agent.com/packages/) | Stable |
| sema-core | The engine: a TypeScript library that runs an agent inside your own program. It calls the model, runs the tools and repeats. | `@sema-agent/core` and its [companion packages](https://sema-agent.com/packages/) | Stable |
| sema-server | The service: the engine behind an HTTP API, so apps, scripts and whole teams can run agent tasks. | `@sema-agent/server` | Stable |
| sema-sdk | A TypeScript client for the service: submit tasks, follow their progress and answer approval requests from your own backend. | `@sema-agent/sdk` | Stable |
| sema-client-core | A library for building your own chat interface: it turns the service's events into messages, approval cards and screen updates. | `@sema-agent/client-core` | Beta |
| sema-settings-schema | A library that checks Sema Agent's configuration files for mistakes before you deploy them. | `@sema-agent/settings-schema` | Stable |
| sema-connectors | Connect agents to GitHub, Gitea and a browser through the Model Context Protocol (MCP), a standard way to give agents tools. | `@sema-agent/connectors` and its [companion packages](https://sema-agent.com/packages/) | Stable |
| sema-deploy | Installer scripts for teams, not ready to use yet. For now, use the installer inside the service package, `@sema-agent/server`. | Not available yet | Preview |
| sema-web-admin | The admin console: a self-hosted web page where a team manages its models, rules, members and running services. | No public image yet | Stable |
| sema-web-client | Use an agent from your browser: start tasks, follow the work and answer approval requests. | No public build yet | Preview |
| sema-desktop | The desktop app for macOS and Windows: give an agent work in a window. It includes its own local engine. | No public download yet | Preview |
| sema-computer-use | The program that lets an agent read windows, click and type in the desktop apps on your computer. | Included in the desktop app | Preview |
| sema-model-catalog | One JSON file that lists model providers: their addresses, protocols and the limits of their models. | No separate download yet; see the [model docs](https://sema-agent.com/models/) | Stable |
| sema-test | Tests and benchmarks that run published releases the way a user would and check the results. | No public download yet | Preview |
| sema-websearch | Web search and page reading for agents, run on your own machine, with several search sources behind one program. | No public download yet | Preview |

Stable: released for everyday use. Beta: available for use, but the API may change before the stable release. Preview: usable, but it may change or lack a part. Coming soon: no code yet.

<!-- repos-table:end -->

## Take part

- Report a bug, request a feature or ask a question: email <hello@sema-agent.com>. The issue tracker here is not open yet.
- Build a [connector](https://sema-agent.com/connectors/build-a-connector/), a [skill](https://sema-agent.com/concepts/skills/) or a [plugin](https://sema-agent.com/concepts/plugins/) and tell us about it.
- Read [CONTRIBUTING](./CONTRIBUTING.md) before you open a pull request, and our [code of conduct](./CODE_OF_CONDUCT.md). Code contributions need a signed contributor license agreement (CLA), and the agreement is not published yet. Until it is, send bug reports and suggestions; those need no signature.
- Found a vulnerability? Read [SECURITY](./SECURITY.md) first, and keep the details out of public issues.

<a name="license"></a>

## License

Most Sema Agent packages use the Business Source License 1.1 (BUSL-1.1). The source is available. It is free for personal use, for work inside your company, and for writing client code, whether you are one person or a company. You need a commercial license from Sema Agent Limited only to ship Sema Agent itself inside a product for customers, or to run it as a hosted service for others. The license text in each package will say this from the next version. Until then, the [license page](https://sema-agent.com/license/) is the reference for permitted use. This scope covers every version already published. Every version already released under BUSL-1.1 becomes Apache-2.0 no later than 2030-07-13. Future versions carry their own date.

`@sema-agent/client-core` and `@sema-agent/agent-types` are MIT, and the connectors are Apache-2.0. The license field in each package's package.json tells you which license it is under, and BUSL-1.1 packages also include the license text and its change date. The [LICENSE](./LICENSE) in this repository is the text for the terminal package.

To discuss a commercial license, email <license@sema-agent.com>.

---

<sub>Claude Code is a product of Anthropic. Sema Agent is an independent project and is not affiliated with or endorsed by Anthropic.</sub>
