<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo.svg" alt="Sema Agent" width="329" height="48">
  </picture>
</h1>

### 让 Agent 团队干活，信号握在你手里

[![npm 版本](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![许可](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-17191d)](#license)

[官网](https://sema-agent.com/zh/) · [文档](https://sema-agent.com/zh/docs/) · [安装](#install) · [扩展](#extend) · [产品](#products) · [路线图](./ROADMAP.zh-CN.md) · [English](./README.md)

</div>

Sema Agent 是一套装在你自己机器上的智能体系统。可以在终端里用，可以作为服务大规模运行，也可以嵌进你自己的产品。模型由你自己带。什么放行、什么先问、什么不许做，由你决定。

<a name="install"></a>

## 安装

macOS 和 Linux：

```sh
curl -fsSL https://sema-agent.com/install.sh | sh
```

Windows PowerShell：

```powershell
irm https://sema-agent.com/install.ps1 | iex
```

也可以用 npm，需要 Node.js 22.19 以上的 22.x，或 24 以上：

```sh
npm install -g @sema-agent/cli
```

脚本把程序装进你的用户目录，不用 sudo，不动系统的 Node.js。机器上没有合用的 Node.js 时，它会下载一份自己用。想先看安装计划，就把脚本下载下来运行 `sh install.sh --dry-run`。Windows 脚本还没有在真实的 Windows 机器上跑过，请先加 `-DryRun` 预览。全部选项见[安装页](https://sema-agent.com/zh/install/)。

## 30 秒上手

```sh
sema onboard        # 先设置一次：接上模型
cd your-project
sema                # 开始干活
```

1. **用 `sema onboard` 设置。** [设置向导](https://sema-agent.com/zh/cli/setup-wizard/)会接上你的模型：选一家厂商、粘贴密钥，或者填任何 OpenAI 兼容端点、Anthropic Messages API 端点。其余各步可以一路按回车。
2. **信任这个文件夹。** 光标一开始停在 “No, exit”。移到 “Yes, I trust this folder” 再按回车。
3. **说你要做什么。** 可以先问“这个项目是做什么的？”需要你批准时，Sema 会把这次调用摆出来等你答复。

写脚本或跑 CI 时用 `sema -p "总结最近一次提交"`，答完就退出。从 Claude Code 过来的话，`sema config sync` 会[复制你的设置、指令文件和技能](https://sema-agent.com/zh/cli/migrate-from-claude-code/)。以后换模型用 `sema model`，改其他配置用 `sema config`。接下来看[快速开始](https://sema-agent.com/zh/cli/quickstart/)。

<a name="architecture"></a>

## 三个部分，各自都能单独上云

每个 agent harness 都有 Brain、Context、Env 这三部分。Sema 的每一部分都能单独放到云上运行。同样三部分也能合回一台笔记本。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="在云上，Brain 是无状态副本，Context 存在 PostgreSQL 或 MySQL 里，Env 是 Kubernetes、E2B 或 SSH 上的沙箱。每次工具调用都先过信号：放行、先问、拒绝。在一台笔记本上，三部分分别是本机进程、本机文件和本机工作目录。" width="100%">
</picture>

| 部分 | 做什么 | 在一台笔记本上 | 在云上 |
|---|---|---|---|
| **大脑** Brain | 运行代理循环，调用你的模型 | 本机进程 | 无状态副本，任务多了就加副本 |
| **现场** Context | 保存会话、检查点和记忆 | 本机文件 | PostgreSQL，或兼容 MySQL 协议的数据库 |
| **双手** Env | 运行工具，读写文件 | 本机工作目录 | Kubernetes、E2B 或 SSH 主机上的沙箱 |

**信号** Signal 管着这三部分。工具动手之前，先由你的规则和权限模式给出答复：放行、先问或拒绝。Sema Agent 里的 Sema 来自希腊语 σῆμα，意思就是信号。

[跟着一次工具调用看架构 →](https://sema-agent.com/zh/architecture/)

## 能用它做什么

- **暂停和续跑。** 任务等审批或用完预算时以 `paused` 停下，等待期间不占进程。使用 SQL 存储时，任何一个服务副本都能从检查点接着跑。
- **带一支团队。** 把活交给[子代理](https://sema-agent.com/zh/concepts/subagents/)和[具名队友](https://sema-agent.com/zh/concepts/teams/)，写成[工作流](https://sema-agent.com/zh/concepts/workflows/)，或者通过 [A2A](https://sema-agent.com/zh/concepts/a2a/) 调用别的系统里的代理。终端里的工作流和 A2A 还是预览。
- **规矩只立一次。** 按工具、命令或路径写[权限规则](https://sema-agent.com/zh/concepts/permissions/)，从六种权限模式里选一种，再给每次运行设花费上限。
- **换模型，换环境。** 换其中一个，另一个不用动。不同角色可以用不同的[模型](https://sema-agent.com/zh/models/)。
- **记住学到的东西。** 指令文件、自动压缩、长期[记忆](https://sema-agent.com/zh/concepts/memory/)和可复用的[技能](https://sema-agent.com/zh/concepts/skills/)。

<a name="extend"></a>

## 按需扩展

扩展包（mods）改任务怎么走，装配代码换用什么零件，协议与接口把 Sema 接进你已有的系统。今天有 837 个扩展点，含已发布和预览。从够用的最低一级开始：

| 级 | 怎么改 | 例如 | 要写代码吗 |
|---|---|---|---|
| 一 | **配置与文件** | 指令文件、[技能](https://sema-agent.com/zh/concepts/skills/)、自定义命令、权限规则 | 不用 |
| 二 | **协议与接口** | [MCP](https://sema-agent.com/zh/concepts/mcp/) 服务器、A2A、[钩子](https://sema-agent.com/zh/concepts/hooks/)、HTTP API、SDK | 要，任何语言 |
| 三 | **扩展包与插件** | 改写工具参数或加终端面板的[扩展包](https://sema-agent.com/zh/concepts/mods/)，打包技能的[插件](https://sema-agent.com/zh/concepts/plugins/) | 扩展包要写 JavaScript，插件可以不写 |
| 四 | **装配代码** | 把引擎当库用，换上自己的模型接入层、工具、存储或沙箱 | 要，TypeScript |
| 五 | **改源码** | 没有扩展点的少数事，例如给官方界面换品牌 | 要 |

- **只用扩展包不等于完全定制。** 它不能注册新工具或模型，也不能替换存储和沙箱。这些用第二级或第四级。
- **管理台和客户端可以自己写**，用公开的接口。目前不提供对第三方实现的兼容性保证，请固定版本，换版本之前先测试。
- **聊天软件和 OA 审批要自己写一个对接程序。** 今天没有现成的适配器。

前四级都不用等 Sema 发版。[看扩展地图 →](https://sema-agent.com/zh/extend/)

<a name="products"></a>

## 产品家族

| 产品 | 是什么 | 状态 | 怎么拿到 | 文档 |
|---|---|---|---|---|
| **终端** | `sema` 命令，终端里的编码智能体 | 已发布 | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) ![版本](https://img.shields.io/npm/v/@sema-agent/cli?label=&color=17191d) | [终端](https://sema-agent.com/zh/cli/) |
| **桌面端** | 窗口里的 Sema，自带本机引擎 | 预览 | 暂无公开下载 | [桌面端](https://sema-agent.com/zh/apps/desktop/) |
| **管理台** | 集中管理团队权限、模型、策略和引擎 | 已发布 | 随服务自部署 | [管理台](https://sema-agent.com/zh/console/) |
| **引擎** | 以库交付的代理循环，嵌进你自己的进程 | 已发布 | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) ![版本](https://img.shields.io/npm/v/@sema-agent/core?label=&color=17191d) | [引擎](https://sema-agent.com/zh/engine/) |
| **服务** | 通过 HTTP 和 SSE 提供引擎，以无状态副本运行 | 已发布 | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) ![版本](https://img.shields.io/npm/v/@sema-agent/server?label=&color=17191d) | [服务](https://sema-agent.com/zh/service/) |
| **SDK** | 调用服务的 TypeScript 客户端，零运行时依赖 | 已发布 | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) ![版本](https://img.shields.io/npm/v/@sema-agent/sdk?label=&color=17191d) | [SDK](https://sema-agent.com/zh/sdk/) |
| **会话运行时** | Sema 各个客户端共用的会话逻辑：对话记录和可操作的审批卡 | 已发布 | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) ![版本](https://img.shields.io/npm/v/@sema-agent/client-core?label=&color=17191d) | [会话运行时](https://sema-agent.com/zh/runtime/) |
| **连接器** | 通过 MCP 把 GitHub、Gitea 和浏览器变成代理的工具 | 已发布 | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) ![版本](https://img.shields.io/npm/v/@sema-agent/connectors?label=&color=17191d) | [连接器](https://sema-agent.com/zh/connectors/) |
| **操作电脑** | 让代理在你批准的应用里点击和输入 | 预览 | 由桌面端承载 | [操作电脑](https://sema-agent.com/zh/apps/computer-use/) |
| **网页搜索** | `WebSearch` 工具，搜索服务由你选 | 已发布 | 终端里运行 `/websearch` | [网页搜索](https://sema-agent.com/zh/cli/web-search/) |
| **网页端** | 在浏览器里跟进会话、处理审批 | 预览 | 尚未公开分发 | [网页端](https://sema-agent.com/zh/apps/web-client/) |
| **安装器** | 用 `sema-up` 规划并执行单机或集群部署 | 已发布 | 包含在 `@sema-agent/server` 里 | [部署](https://sema-agent.com/zh/deploy/) |

**今天的网页搜索。** `WebSearch` 一次用一个后端：Brave、Tavily 或自建的 SearXNG（不推荐）。也可以填一个兼容 Brave 接口的网关。**即将推出：** Sema 自己的聚合搜索服务，基于 Nólë 改造。它挨个尝试多个来源，一家没有结果就自动换下一家。见[路线图](./ROADMAP.zh-CN.md#连接器)。

<details>
<summary><b>npm 包</b></summary>

<br>

包名链接到各自的文档页。版本、Node.js 要求和依赖关系见[包总览](https://sema-agent.com/zh/packages/)。

| 包 | 用来做什么 | 许可 |
|---|---|---|
| [`@sema-agent/cli`](https://sema-agent.com/zh/packages/cli/) | 在终端里运行 `sema` | BUSL-1.1 |
| [`@sema-agent/core`](https://sema-agent.com/zh/packages/core/) | 把引擎嵌进 Node.js 程序 | BUSL-1.1 |
| [`@sema-agent/server`](https://sema-agent.com/zh/packages/server/) | 把引擎作为 HTTP 和 SSE 服务运行 | BUSL-1.1 |
| [`@sema-agent/sdk`](https://sema-agent.com/zh/packages/sdk/) | 从 TypeScript 调用服务 | BUSL-1.1 |
| [`@sema-agent/client-core`](https://sema-agent.com/zh/packages/client-core/) | 做自己的会话界面 | MIT |
| [`@sema-agent/local-host`](https://sema-agent.com/zh/packages/local-host/) | 在客户端之间共用本机目录、文件锁和引擎发现 | BUSL-1.1 |
| [`@sema-agent/connectors`](https://sema-agent.com/zh/packages/connectors/) | 启动连接器 | Apache-2.0 |
| [`@sema-agent/connector-github`](https://sema-agent.com/zh/packages/connector-github/) | 连接 GitHub 或 GitHub Enterprise Server | Apache-2.0 |
| [`@sema-agent/connector-gitea`](https://sema-agent.com/zh/packages/connector-gitea/) | 连接 Gitea | Apache-2.0 |
| [`@sema-agent/connector-browser`](https://sema-agent.com/zh/packages/connector-browser/) | 给代理一个隔离的无界面浏览器 | Apache-2.0 |
| [`@sema-agent/connectors-contract`](https://sema-agent.com/zh/packages/connectors-contract/) | 照着带类型的格式写连接器 | Apache-2.0 |
| [`@sema-agent/core-stores-sql`](https://sema-agent.com/zh/packages/core-stores-sql/) | 把引擎的数据存进 PostgreSQL 或 MySQL | BUSL-1.1 |
| [`@sema-agent/tool-batch-summaries`](https://sema-agent.com/zh/packages/tool-batch-summaries/) | 用一句话总结每批工具调用 | BUSL-1.1 |
| [`@sema-agent/memory-control-plane-conformance`](https://sema-agent.com/zh/packages/memory-control-plane-conformance/) | 检验自己写的记忆存储 | BUSL-1.1 |
| [`@sema-agent/settings-schema`](https://sema-agent.com/zh/packages/settings-schema/) | 校验配置文件 | BUSL-1.1 |
| [`@sema-agent/primitives`](https://sema-agent.com/zh/packages/primitives/) | 检测并遮盖密钥，检查工具名 | BUSL-1.1 |
| [`@sema-agent/mods-kernel`](https://sema-agent.com/zh/packages/mods-kernel/) | 查扩展包的事件和注册规则 | BUSL-1.1 |
| [`@sema-agent/agent-types`](https://sema-agent.com/zh/packages/agent-types/) | 只用代理 SDK 的类型，不带运行时 | MIT |
| [`@sema-agent/wiki-gate`](https://sema-agent.com/zh/packages/wiki-gate/) | 检查文档和它引用的源码是否一致 | BUSL-1.1 |

</details>

## 文档

文档是一张矩阵：61 个功能模块，每个产品一列。可以挑一个功能，看各个产品怎么处理它，也可以从分区进入。

| 我想 | 从这里开始 |
|---|---|
| 在终端里用 Sema | [快速开始](https://sema-agent.com/zh/cli/quickstart/) · [终端文档](https://sema-agent.com/zh/cli/) |
| 用桌面端或浏览器 | [网页端与桌面端](https://sema-agent.com/zh/apps/) |
| 弄懂它怎么工作 | [架构](https://sema-agent.com/zh/architecture/) · [概念](https://sema-agent.com/zh/concepts/) |
| 在它上面开发 | [引擎](https://sema-agent.com/zh/engine/) · [服务](https://sema-agent.com/zh/service/) · [SDK](https://sema-agent.com/zh/sdk/) · [会话运行时](https://sema-agent.com/zh/runtime/) |
| 接模型和工具 | [模型目录](https://sema-agent.com/zh/models/) · [连接器](https://sema-agent.com/zh/connectors/) |
| 给团队部署 | [部署与运维](https://sema-agent.com/zh/deploy/) · [管理台](https://sema-agent.com/zh/console/) · [企业](https://sema-agent.com/zh/enterprise/) |
| 跨产品查一个功能 | [文档矩阵](https://sema-agent.com/zh/docs/) |

跨产品的专题：

| 专题 | 讲什么 |
|---|---|
| [扩展与定制](https://sema-agent.com/zh/extend/overview/) | 加工具、换零件、接企业系统、自己写管理台与客户端 |
| [安全、隐私与合规](https://sema-agent.com/zh/security/) | 安全模型、数据流向、保留与删除、凭据、审计 |
| [多代理与自动化](https://sema-agent.com/zh/multi-agent/) | 子代理、团队与工作流，结果验证，后台、定时与 CI 运行 |
| [人在环](https://sema-agent.com/zh/human-in-the-loop/) | 审批、工具的副作用、运行中插话与接管 |
| [可靠性与长任务](https://sema-agent.com/zh/reliability/) | 断线恢复、暂停、续跑与回退，跨机器接续 |
| [专题指南](https://sema-agent.com/zh/guides/) | 模型路由、成本、上下文、提示词、记忆、文件、教程 |

## 路线图

正在做的有：从 `/` 菜单启动内置工作流，兼容自带界面的 Claude Code 社区插件，全团队共用一套连接器，聚合搜索服务。[路线图](./ROADMAP.zh-CN.md)按产品列出每一项和它的状态。

## 怎么做出来的

Agent 团队在人的指挥下写代码、测试、互审，由 Claude Fable 编排主导。据团队估算，每月用掉 1 万亿以上 token。做法随新模型和业界最新研究一起往前走。[看数字和量法](https://sema-agent.com/zh/numbers/)。

## 参与

- [报告问题、提需求或提问](https://github.com/sema-agent/sema/issues/new/choose)。
- 写一个[连接器](https://sema-agent.com/zh/connectors/build-a-connector/)、[技能](https://sema-agent.com/zh/concepts/skills/)或[插件](https://sema-agent.com/zh/concepts/plugins/)，然后告诉我们。
- 提 pull request 之前请读[参与方式](./CONTRIBUTING.md#参与方式)和[行为准则](./CODE_OF_CONDUCT.md)。
- 发现安全漏洞，请先读[安全策略](./SECURITY.md#sema-agent-安全策略)，不要在公开 issue 里写细节。

<!-- TODO(maintainers): add the community channel (chat or forum) here once it exists. -->

<a name="license"></a>

## 许可

Sema Agent 是源码可得（source-available）软件。多数包采用 Business Source License 1.1：个人、教育、研究和其他非商业用途免费，包括用在生产上；商用生产需要商业授权。2030-07-13 起，代码转为 Apache-2.0。

`@sema-agent/client-core` 和 `@sema-agent/agent-types` 是 MIT，连接器是 Apache-2.0。每个包以它自带的许可文件为准。本仓的 [LICENSE](./LICENSE) 是终端那个包的许可全文。

<!-- TODO(maintainers): publish a contact address for commercial licensing and replace the sentence below. -->
要谈商业授权，请开一个[提问 issue](https://github.com/sema-agent/sema/issues/new/choose) 说明来意，不要写保密内容。

---

<sub>Claude Code 和 Claude Fable 是 Anthropic 的产品。Sema Agent 是独立项目，与 Anthropic 没有隶属关系，也未获其背书。</sub>
