# Sema Agent roadmap

[中文](./ROADMAP.zh-CN.md) · [Full roadmap on the website](https://sema-agent.com/roadmap/)

What is coming to each Sema Agent product. These are the highlights; every item is on the [website roadmap](https://sema-agent.com/roadmap/). For what you can use today, see the [docs](https://sema-agent.com/docs/). Items carry no dates, and plans can change.

| Status | Meaning |
|---|---|
| **Preview** | It works, and it may still change |
| **In progress** | Being built, not in a stable release yet |
| **Planned** | We will build it. Work has not started |
| **Exploring** | We are still comparing approaches |

## Terminal

| Item | What it gives you | Status |
|---|---|---|
| Dynamic workflows | The model writes a script that runs subagents in stages. Follow or stop it in `/workflows` | Preview |
| Call agents in other systems (A2A) | Register an agent you already have, and the model can ask it questions or hand it work | Preview |
| Slash commands for built-in workflows | Start a review, a discussion or a combined answer from the `/` menu, with a cost limit for that run | In progress |
| Resume a failed workflow run | Continue from the panel after a failure. Agents that finished keep their results | In progress |
| Answer questions from workflow members | Answer an agent inside a workflow when it needs a decision, and it carries on | In progress |
| Compatibility with community interface plugins | Install Claude Code community plugins that add panels, buttons and commands, with no code changes | In progress |
| Memory sync across devices | Keep the same memory on every computer you use | In progress |
| Delete a single session | Remove one session from the terminal and the engine, and restore it if you change your mind | In progress |
| Advisor model | Let your main model consult a stronger one when a problem is hard | Planned |
| Use a Windows PC as an execution device | Run tools from a cloud session on a Windows PC you enroll | Planned |
| Local MCP servers in cloud sessions | Let a cloud session call MCP servers that you register on your own computer | Planned |

## Engine

| Item | What it gives you | Status |
|---|---|---|
| Automatic memory consolidation | Merge overlapping memories so that search returns the current version first. Off by default | Preview |
| Workflow-wide spending cap | One dollar limit for a whole workflow, counted across every agent | In progress |
| Workflows bundled in mods | Ship workflows and agent definitions inside a mod, as one package | In progress |
| Load TypeScript plugins directly | Load code hooks from TypeScript and JSX source, with no bundling step | In progress |
| Message a running background agent | Add or correct instructions while a background subagent is still working | In progress |
| Failover after a mid-reply disconnect | If a reply breaks off, the next model in your fallback chain answers again from the start | Planned |
| Toggle mods without a restart | Turn a mod on or off from the next run | Exploring |
| Code mode for tool calls | Let the model chain several tool calls in one short script, under the same permission rules | Exploring |
| A standing personal assistant | A long-lived agent that delegates work, follows up and comes to you when it matters | Exploring |

## Service

| Item | What it gives you | Status |
|---|---|---|
| Start a workflow by name | Submit a workflow name and arguments, and the service starts it directly | In progress |
| Task budgets that carry across pauses | One cost and token limit covers a task from start to finish | In progress |
| Consolidation and erasure for database-backed memory | Consolidate memory kept in PostgreSQL or MySQL, trace its source, and erase it by entry or session | In progress |
| Stop a member's work when they leave | Removing a member from a space stops the tasks, approvals and schedules they started there | In progress |
| Reuse MCP connections between turns | Connect to an MCP server once and keep it for later turns | In progress |
| Saved agent teams | Save roles, models and limits as one definition, and start the team by name | Planned |
| Layered memory for organizations and projects | Separate memory for the organization, the project and the person, each with its own access rules | Planned |
| Sessions triggered by external events | A monitoring alert or a build result can start work in an idle session | Planned |
| Deliver large files | Store large outputs in your own object storage, with download links | Planned |

## SDK

| Item | What it gives you | Status |
|---|---|---|
| Open a session before the first message | Show panels and slash commands before the user says anything, without calling a model | In progress |
| Pass request metadata to MCP tools | Trace each MCP tool call back to the request that caused it | In progress |
| Pass per-run data to extensions | Give extensions data for one run, for example a list to check the result against | In progress |
| Safely retry attachment uploads | Retry an upload after a network failure, and the service keeps one copy | Planned |

## Session runtime

| Item | What it gives you | Status |
|---|---|---|
| More detail in the workflow panel | Show who is running, who stopped at a spending cap and which outputs are excerpts | In progress |
| See who answered an approval first | See who answered an approval first when it is open in two windows | In progress |
| Restore your last session choices | Reopen a session with the permission mode and reasoning effort you chose | Planned |

## Admin console

| Item | What it gives you | Status |
|---|---|---|
| Pick an engine and connect | Sign in, pick an engine and connect, without copying an address | In progress |
| Sign in to the console with standard OIDC | Connect a standard OIDC identity provider with its issuer URL | Planned |
| Submit personal skills to the team library | Members submit their own skills, and someone else approves them for the team | Planned |
| Allowed mods per space | Choose which mods each space may load | Planned |
| Run overview by person | See sessions, subagents and workflows by person, with status and usage, and stop any of them | Planned |
| Self-service API keys | Members create their own API tokens | Planned |
| Rolling spend limits in one place | Manage spend limits over a rolling window next to the per-person limits | Exploring |

## Web and desktop

| Item | What it gives you | Status |
|---|---|---|
| Desktop app | Sema in a window on macOS and Windows, with its own local engine. No public download yet | Preview |
| Standalone web client | The same session interface in a browser, connected to an engine you deploy. Not publicly distributed yet | Preview |
| Computer use | With your approval, an agent reads windows, clicks and types | Preview |
| Work in your own browser | An agent reads pages, clicks and fills in forms in your own Chrome or Edge | Preview |
| One-click device setup on desktop | Let a cloud engine work on this computer with one click | In progress |
| Manage scheduled tasks in the interface | Create, view and cancel scheduled tasks in the interface | In progress |
| Extension store listing and more platforms | Install the extension from the Chrome and Edge stores, on Windows and Linux too | Planned |
| Projects in the desktop app | Group related sessions, instructions and folders into a project | Planned |
| Cloud sessions that use your computer | Let an agent on a cloud engine work with apps on your computer, with approval given there | Exploring |

## Connectors

| Item | What it gives you | Status |
|---|---|---|
| Aggregated search service | A search service built on Nólë. It tries sources in turn and stops at the first one that returns results | In progress |
| Shared connectors for a whole team | Deploy connectors once for a team. Each call carries the identity of the member behind it | In progress |
| Authorize a connector from a link | Authorize a connector in the browser, with no token to paste | Planned |
| Central storage and revocation for connector tokens | Keep connector tokens encrypted in the admin console, and revoke them there | Planned |
| Slack connector | Give agents Slack as a set of tools | Planned |
| Shared GitHub Enterprise Server connector | Run the GitHub Enterprise Server connector as a shared team service | Planned |
| Computer use in an isolated VM | Computer use inside a separate virtual machine, away from your desktop | Exploring |

## Deployment and operations

| Item | What it gives you | Status |
|---|---|---|
| Wait for cluster capacity | A task waits briefly when sandbox nodes are full, then starts as soon as there is room | In progress |
| Per-user permission limits from a local file | Stop chosen users from bypassing permission prompts, without the admin console | In progress |
| See which settings took effect | See which settings were applied, which were not, and why | In progress |
| Sandbox tools and credentials per scenario | Give each custom scenario only the tools and credentials it needs | Planned |

## Models

| Item | What it gives you | Status |
|---|---|---|
| Mark a model as needing no key | Connect a local model that checks no key, without a placeholder | In progress |
| Import multiple models and tiers at once | Bring all models and tiers over from another model switcher at once | Planned |
| Automatic model catalog updates | Keep up with new models, context windows and output limits | Planned |
| Connect a model by signing in to the provider | Connect a model by signing in to its provider in the browser | Exploring |

## npm packages

| Item | What it gives you | Status |
|---|---|---|
| Database storage package for the engine | Store engine state in PostgreSQL or a MySQL-family database when you embed the engine | Preview |
| Conformance tests for memory stores | Check that a memory store you wrote behaves correctly across processes and restarts | Preview |

Missing something? [Open a feature request](https://github.com/sema-agent/sema/issues/new/choose) and describe what you are trying to get done.
