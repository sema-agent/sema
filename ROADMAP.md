# Roadmap

[中文](#路线图)

Three lists and no dates. An item moves up when it ships in a published package. What is public and what is not is tracked in the [README](./README.md#what-is-public-today-and-what-is-not).

## Here today

- **A complete agent engine, delivered as a library.** Tools, MCP, sessions, memory, context compaction, checkpoints, subagents and workflows.
- **A service you host yourself.** Stateless replicas over an external database, asynchronous tasks, streams that pick up after a disconnect, and human approval.
- **A terminal and an SDK.** Use Sema directly, or call the service from your own system.
- **Tasks that pause and resume.** Four outcomes, `completed`, `failed`, `blocked` and `paused`. A paused task can continue in another process or on another machine.
- **Six execution environments.** `host`, `local-docker`, `e2b`, `k8s`, `ssh` and `adb`.
- **The first connectors.** GitHub, Gitea and a browser, with the token kept inside the connector process and permission granted per tool.
- **Ways to extend it.** MCP, skills, hooks, plugins, mods and A2A.
- **Central management.** The admin console configures models, tools and policies, with release approval and rollback. How outside users install it is still being sorted out.
- **A register of known limits inside the product.** `sema known-limits`.

## Being built

- **Multi-agent orchestration.** A team of agents whose division of work, reporting and stopping you can follow: who is doing what, how far along, at what cost.
- **Plugin and extension compatibility.** The goal is that plugins people already use with Claude Code install and work unchanged, and behave the same in the terminal and on the web.
- **A cleaner kernel.** Split modules, less redundancy and more extension points, so that later features can be built as extensions.
- **Memory.** Personal, project and organization memory kept apart. Every memory has a source, can be corrected and can be deleted, and sharing asks first.

## Where it is going

- **Agent teams you can save and reuse.** Members, roles, models, permissions and process in one definition that can be shared, versioned and resumed after an interruption.
- **An agent that stays on.** It watches the work in progress and puts the decisions that need you at the front.
- **Team and enterprise.** Start agent teams from approved versions in a multi-tenant deployment, with permissions and budgets managed per organization.
- **Enterprise features as extensions.** Companies build their own processes on the public extension points and interfaces.
- **More connectors.** Managed identity and token custody, gateways for chat tools, and code platforms inside company networks.
- **Desktop and computer use.** Signing, automatic updates and more platforms. A cloud task can use your own computer once you authorize it.
- **Out of the box.** A self-hosted install that runs from scratch with one command again, manuals in English and Chinese, and a docs site.

---

# 路线图

三张清单，不写日期。一项内容随已发布的包交付之后，才往上挪一格。哪些公开、哪些还没公开，记在 [README](./README.zh-CN.md#今天公开了什么还没公开什么) 里。

## 已经有

- **完整的代理引擎，以库交付。** 工具、MCP、会话、记忆、上下文压缩、检查点、子代理、工作流。
- **可以自己部署的服务。** 无状态副本加外部数据库，支持异步任务、断线续流和人工审批。
- **终端与 SDK。** 直接用，或者从你自己的系统里调用服务。
- **任务可停可续。** 结局只有四种，`completed`、`failed`、`blocked`、`paused`。停下的任务能在另一个进程或另一台机器上接着跑。
- **六种执行环境。** `host`、`local-docker`、`e2b`、`k8s`、`ssh`、`adb`。
- **第一批连接器。** GitHub、Gitea 和浏览器。令牌只留在连接器进程里，按工具授权。
- **扩展的入口。** MCP、技能、hooks、插件、扩展包（mod）和 A2A。
- **统一管理。** 管理台可以配置模型、工具和策略，带发布审批和版本回退。对外的安装方式还在整理。
- **产品自带已知限制清单。** `sema known-limits`。

## 正在做

- **多代理编排。** 一组代理怎么分工、怎么汇报、怎么停，都看得清楚，包括谁在做、做到哪、花了多少。
- **插件与扩展兼容。** 目标是大家已经在 Claude Code 上用的插件，不改就能装、能用，在终端和网页里表现一致。
- **更干净的内核。** 拆分模块，减少冗余，补齐扩展口，让后面的功能更多通过扩展来做。
- **记忆体系。** 个人、项目、组织的记忆分开。每条记忆有出处，能纠正，能删除，共享之前先确认。

## 要做到

- **可保存、可复用的代理团队。** 成员、角色、模型、权限和流程存成一份定义，能分享，能管版本，中断后接着跑。
- **常驻的代理。** 替你盯着正在进行的工作，把需要你决定的事放到最前面。
- **团队与企业。** 在多租户部署里按批准过的版本启动代理团队，按组织管理权限和预算。
- **企业功能走扩展。** 企业用公开的扩展口和接口搭自己的流程。
- **更多连接器。** 托管身份与令牌保管、聊天工具网关、企业内网的代码平台。
- **桌面端与操作电脑。** 签名、自动更新、更多平台。云端任务经你授权后可以用你自己的电脑。
- **开箱体验。** 自部署恢复成一条命令从零装到底，手册中英双语，文档站上线。
