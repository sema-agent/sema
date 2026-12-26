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

[官网](https://sema-agent.com/zh/) · [文档](https://sema-agent.com/zh/docs/) · [安装](#install) · [扩展](#extend) · [产品](#products) · [仓库](#相关仓库) · [路线图](./ROADMAP.zh-CN.md) · [English](./README.md)

</div>

Sema Agent 是一套装在你自己机器上的智能体（agent，下文称“代理”）系统。可以在终端（`sema` 命令）里用，可以作为服务大规模运行，也可以嵌进你自己的产品。用哪个模型由你选。什么放行、什么先询问、什么拒绝，由你决定。

这个仓库放安装脚本、路线图和 issue，并指向其他所有内容。要改某个产品的源码，请去它自己的仓库，例如终端在 [sema-cli](https://github.com/sema-agent/sema-cli)，引擎在 [sema-core](https://github.com/sema-agent/sema-core)。全部仓库见[相关仓库](#相关仓库)。

<a name="install"></a>

## 安装

这里装的是终端程序，也就是 `sema` 命令。你还需要一个能用的模型：某家厂商的 API 密钥，或者公司网关、本机服务（例如 Ollama）的地址。Sema 不带密钥，也没有默认模型。

macOS 和 Linux：

```sh
curl -fsSL https://sema-agent.com/install.sh | sh
```

Windows PowerShell。这个脚本还没有在真实的 Windows 机器上跑过，请先预览，或者改用 npm。这一条只打印计划，什么都不改：

```powershell
& ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -DryRun
```

这一条才安装：

```powershell
irm https://sema-agent.com/install.ps1 | iex
```

也可以用 npm，需要 Node.js 22.19 以上的 22.x，或 24 以上：

```sh
npm install -g @sema-agent/cli
```

脚本把程序装进你的用户目录，不用 sudo，不动系统的 Node.js。机器上没有合用的 Node.js 时，脚本会另外下载一份，只给 Sema 用。如果脚本提示它的目录不在 `PATH` 里，把它打印的那一行加进去，再开一个新终端。在 macOS 和 Linux 上想先看安装计划，运行这一条，它什么都不改：

```sh
curl -fsSL https://sema-agent.com/install.sh | sh -s -- --dry-run
```

运行 `sema --version` 可以确认装好了。全部选项见[安装页](https://sema-agent.com/zh/install/)。

## 30 秒上手

`sema onboard` 接上模型，只需做一次。后两条在你的项目里启动 Sema。请一条一条运行，把 `your-project` 换成你自己的目录：

```sh
sema onboard
cd your-project
sema
```

1. **用 `sema onboard` 设置。** [设置向导](https://sema-agent.com/zh/cli/setup-wizard/)会接上你的模型：选一家厂商、粘贴 API 密钥、选中模型，或者填任何 OpenAI 兼容端点、Anthropic Messages API 端点。看到 `✓ ok` 就是模型答复了。其余步骤都可以直接按回车。向导走完会在当前目录启动 Sema。如果这里不是你的项目，选 “No, exit”，再接着运行下一条命令。
2. **信任这个文件夹。** 光标一开始停在 “No, exit”。移到 “Yes, I trust this folder” 再按回车。
3. **说你要做什么。** 可以先问“这个项目是做什么的？”Sema 会读取需要的文件，然后回答。输入 `/exit` 退出，以后用 `sema -c` 接着聊。

默认情况下，需要你批准的操作会先交给一个分类模型判断：安全的直接运行，危险的拦下，判断不了的再来问你。想每次都自己批，用 `sema --permission-mode default` 启动。哪里不对，就运行 `sema doctor`。

在脚本或自动构建（CI）里用 `sema -p "总结最近一次提交"`，答完就退出。从 Claude Code 过来的话，`sema config sync` 会[复制你的设置、指令文件和技能](https://sema-agent.com/zh/cli/migrate-from-claude-code/)。以后换模型用 `sema model`，改其他配置用 `sema config`。接下来看[快速开始](https://sema-agent.com/zh/cli/quickstart/)。

<a name="architecture"></a>

## 三个部分，各自都能单独上云

把模型变成能干活的代理，要靠模型外面的那套软件，业内叫 agent harness。每个 harness 都有三部分：大脑（Brain）、现场（Context）和双手（Env）。Sema 的每一部分都能单独放到云上运行，也可以全部装在一台笔记本上。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="在云上，Brain 是无状态副本，Context 存在 PostgreSQL 或 MySQL 里，Env 是 Kubernetes、E2B 或 SSH 上的沙箱。每次工具调用都先过信号：放行、询问或拒绝。在一台笔记本上，三部分分别是本机进程、本机文件和本机工作目录。" width="100%">
</picture>

| 部分 | 做什么 | 在一台笔记本上 | 在云上 |
|---|---|---|---|
| **大脑** Brain | 运行代理循环：调用你的模型，运行它要用的工具，如此反复 | 本机进程 | 无状态副本，任务多了就加副本 |
| **现场** Context | 保存会话、记忆，以及暂停的任务续跑要用的检查点 | 本机文件 | PostgreSQL，或兼容 MySQL 协议的数据库 |
| **双手** Env | 运行工具，读写文件 | 本机工作目录 | Kubernetes、E2B（托管沙箱服务）或 SSH 主机上的沙箱 |

**信号** Signal 管着这三部分。工具运行之前，信号会拿这次调用对照你的规则和权限模式，结果只有三种：放行、询问你，或者拒绝。Sema Agent 里的 Sema 来自希腊语 σῆμα，意思就是信号。

[跟着一次工具调用看架构 →](https://sema-agent.com/zh/architecture/)

## 能用它做什么

- **暂停和续跑。** 任务需要审批时会暂停，状态是 `paused`，等待期间不需要任何进程一直开着。也可以设成用完[预算](https://sema-agent.com/zh/concepts/budgets/)时暂停，而不是失败。服务把状态存进 SQL 数据库时，任何一个副本都能接着跑。
- **带一支团队。** 把一件事交给[子代理](https://sema-agent.com/zh/concepts/subagents/)，让几个有名字的[队友](https://sema-agent.com/zh/concepts/teams/)互相发消息协作，把步骤写成[工作流](https://sema-agent.com/zh/concepts/workflows/)，或者通过 [A2A](https://sema-agent.com/zh/concepts/a2a/)（Agent2Agent）调用别的系统里的代理。在终端里，工作流和 A2A 还处于预览阶段。
- **规矩只立一次。** 按工具、命令或路径写[权限规则](https://sema-agent.com/zh/concepts/permissions/)，从六种[权限模式](https://sema-agent.com/zh/cli/permission-modes/)里选一种，再给每次运行设上限，按金额或按 token 都行。
- **换模型，换环境。** 换其中一个，另一个不用动。不同角色可以用不同的[模型](https://sema-agent.com/zh/models/)。
- **记住学到的东西。** 指令文件、长对话自动压缩、长期[记忆](https://sema-agent.com/zh/concepts/memory/)和可复用的[技能](https://sema-agent.com/zh/concepts/skills/)。

<a name="extend"></a>

## 按需扩展

扩展包（mods）改变任务的执行过程。装配代码是你围绕引擎写的程序，用来替换它的部件。协议与接口把 Sema 接进你已有的系统。现在共有 [837 个扩展点](https://sema-agent.com/zh/extend/overview/)，包括已发布的和预览中的。从够用的最低一级开始：

| 级 | 怎么改 | 例如 | 要写代码吗 |
|---|---|---|---|
| 一 | **配置与文件** | 指令文件、[技能](https://sema-agent.com/zh/concepts/skills/)、自定义命令、权限规则 | 不用 |
| 二 | **协议与接口** | [MCP](https://sema-agent.com/zh/concepts/mcp/)（模型上下文协议）服务器、A2A、[钩子](https://sema-agent.com/zh/concepts/hooks/)、HTTP API、SDK | 要，任何语言；SDK 用 TypeScript |
| 三 | **扩展包与插件** | 改写工具参数或加终端面板的[扩展包](https://sema-agent.com/zh/concepts/mods/)，打包技能的[插件](https://sema-agent.com/zh/concepts/plugins/) | 扩展包要写 JavaScript，插件可以不写 |
| 四 | **装配代码** | 把引擎当库用，换上自己的模型接入层、工具、存储或沙箱 | 要，TypeScript |
| 五 | **改源码** | 没有扩展点的少数事，例如给官方界面换品牌 | 要 |

- **只用扩展包不等于完全定制。** 它不能注册新工具或模型，也不能替换存储和沙箱。加模型改配置（第一级），加工具用 MCP（第二级），换存储或沙箱写装配代码（第四级）。
- **管理台和客户端可以自己写**，用公开的接口。目前不提供对第三方实现的兼容性保证，请固定版本，换版本之前先测试。
- **聊天软件和 OA 审批要自己写一个对接程序。** 目前没有现成的适配器。

前四级的改动由你自己发布，不用等 Sema 发版。[看扩展地图 →](https://sema-agent.com/zh/extend/)

<a name="products"></a>

## 产品家族

| 产品 | 是什么 | 状态 | 怎么拿到 | 文档 |
|---|---|---|---|---|
| **终端** | `sema` 命令，终端里的编码代理 | 稳定 | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) ![版本](https://img.shields.io/npm/v/@sema-agent/cli?label=&color=17191d) | [终端](https://sema-agent.com/zh/cli/) |
| **桌面端** | 窗口里的 Sema，自带本机引擎 | 预览 | 暂无公开下载 | [桌面端](https://sema-agent.com/zh/apps/desktop/) |
| **管理台** | 集中管理团队权限、模型、策略和引擎 | 稳定 | 自部署，[自己构建镜像](https://sema-agent.com/zh/console/build-from-source/) | [管理台](https://sema-agent.com/zh/console/) |
| **引擎** | 把代理循环做成库，嵌进你自己的程序 | 稳定 | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) ![版本](https://img.shields.io/npm/v/@sema-agent/core?label=&color=17191d) | [引擎](https://sema-agent.com/zh/engine/) |
| **服务** | 通过 HTTP 和服务器推送事件（SSE）提供引擎，以无状态副本运行 | 稳定 | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) ![版本](https://img.shields.io/npm/v/@sema-agent/server?label=&color=17191d) | [服务](https://sema-agent.com/zh/service/) |
| **SDK** | 调用服务的 TypeScript 客户端，零运行时依赖 | 稳定 | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) ![版本](https://img.shields.io/npm/v/@sema-agent/sdk?label=&color=17191d) | [SDK](https://sema-agent.com/zh/sdk/) |
| **会话运行时** | Sema 各个客户端共用的会话逻辑：对话记录和可操作的审批卡 | 稳定 | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) ![版本](https://img.shields.io/npm/v/@sema-agent/client-core?label=&color=17191d) | [会话运行时](https://sema-agent.com/zh/runtime/) |
| **连接器** | 通过 MCP 把 GitHub、Gitea 和浏览器变成代理的工具 | 稳定 | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) ![版本](https://img.shields.io/npm/v/@sema-agent/connectors?label=&color=17191d) | [连接器](https://sema-agent.com/zh/connectors/) |
| **操作电脑** | 让代理在桌面应用里点击和输入 | 预览 | 包含在桌面端里 | [操作电脑](https://sema-agent.com/zh/apps/computer-use/) |
| **网页搜索** | `WebSearch` 工具，搜索服务由你选 | 稳定 | 终端里运行 `/websearch` | [网页搜索](https://sema-agent.com/zh/cli/web-search/) |
| **网页端** | 在浏览器里跟进会话、处理审批 | 预览 | 尚未公开分发 | [网页端](https://sema-agent.com/zh/apps/web-client/) |
| **安装器** | 用 `sema-up` 规划并执行单机或集群部署 | 稳定 | 包含在 `@sema-agent/server` 里 | [部署](https://sema-agent.com/zh/deploy/) |

**现有的网页搜索。** `WebSearch` 一次用一个后端：Brave、Tavily 或自建的 SearXNG（结果质量不稳定，不推荐）。也可以填一个兼容 Brave 接口的网关。**即将推出：** Sema 自己的聚合搜索服务，基于开源的聚合搜索项目 Nólë。它依次尝试多个来源，一家没有结果就换下一家。见[路线图](./ROADMAP.zh-CN.md#连接器)。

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
| [`@sema-agent/local-host`](https://sema-agent.com/zh/packages/local-host/) | 让几个客户端共用本机目录和文件锁，并找到正在运行的引擎 | BUSL-1.1 |
| [`@sema-agent/connectors`](https://sema-agent.com/zh/packages/connectors/) | 启动连接器 | Apache-2.0 |
| [`@sema-agent/connector-github`](https://sema-agent.com/zh/packages/connector-github/) | 连接 GitHub 或 GitHub Enterprise Server | Apache-2.0 |
| [`@sema-agent/connector-gitea`](https://sema-agent.com/zh/packages/connector-gitea/) | 连接 Gitea | Apache-2.0 |
| [`@sema-agent/connector-browser`](https://sema-agent.com/zh/packages/connector-browser/) | 给代理一个隔离的无界面浏览器 | Apache-2.0 |
| [`@sema-agent/connectors-contract`](https://sema-agent.com/zh/packages/connectors-contract/) | 按带类型的数据格式（schema）写连接器 | Apache-2.0 |
| [`@sema-agent/core-stores-sql`](https://sema-agent.com/zh/packages/core-stores-sql/) | 把引擎的状态存进 PostgreSQL 或 MySQL | BUSL-1.1 |
| [`@sema-agent/tool-batch-summaries`](https://sema-agent.com/zh/packages/tool-batch-summaries/) | 用一句话总结每批工具调用 | BUSL-1.1 |
| [`@sema-agent/memory-control-plane-conformance`](https://sema-agent.com/zh/packages/memory-control-plane-conformance/) | 检验自己写的记忆存储 | BUSL-1.1 |
| [`@sema-agent/settings-schema`](https://sema-agent.com/zh/packages/settings-schema/) | 校验配置文件 | BUSL-1.1 |
| [`@sema-agent/primitives`](https://sema-agent.com/zh/packages/primitives/) | 检测并遮盖密钥等敏感信息，检查工具名 | BUSL-1.1 |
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

跨产品的专题：[编排](https://sema-agent.com/zh/orchestration/) · [企业管理](https://sema-agent.com/zh/enterprise/overview/) · [扩展与定制](https://sema-agent.com/zh/extend/overview/) · [安全、隐私与合规](https://sema-agent.com/zh/security/) · [多代理与自动化](https://sema-agent.com/zh/multi-agent/) · [审批与人工接管](https://sema-agent.com/zh/human-in-the-loop/) · [可靠性与长任务](https://sema-agent.com/zh/reliability/) · [专题指南](https://sema-agent.com/zh/guides/)

## 路线图

正在做的有：从终端的 `/` 菜单启动内置工作流，兼容自带界面的 Claude Code 社区插件，全团队共用一套连接器，聚合搜索服务。[路线图](./ROADMAP.zh-CN.md)按产品列出每一项和它的状态。

## 团队怎么做

Agent 团队在人的指挥下写代码、测试、互审，由 Claude Fable 编排。据团队估算，每月用掉 1 万亿以上 token。有了新模型和新研究，做法也跟着改进。[看数字和统计方法](https://sema-agent.com/zh/numbers/)。

## 修改本仓

没有依赖要装，也不用构建。`install.sh` 是 POSIX `sh`，`install.ps1` 是 PowerShell，官网发的就是这两个文件。改了 `install.sh`，这样检查：

```sh
git clone https://github.com/sema-agent/sema.git && cd sema
sh -n install.sh
sh install.sh --dry-run
```

`sh -n` 检查语法，`--dry-run` 只打印计划，什么都不改。然后真装一次，装进单独的目录：

```sh
SEMA_INSTALL_ROOT="$HOME/sema-test" sh install.sh --no-onboard
```

最后一条打印出 `Sema Agent 装好了。` 就是通过，用完删掉 `~/sema-test`。本仓没有自动化测试。两个脚本的写法要求见[参与方式](./CONTRIBUTING.md#参与方式)。

## 相关仓库

每个产品在自己的仓库里开发。本仓 `sema` 是总入口。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/brand/map-dark.svg">
  <img src="assets/brand/map-light.svg" alt="系统图，画着本仓以外的 15 个仓库。客户端：sema-cli、sema-client-core、sema-web-client、sema-desktop。信号：sema-web-admin。大脑：sema-core、sema-server。现场：它的存储随 sema-core 提供。双手：sema-connectors、sema-computer-use，以及规划中的 sema-websearch。工具：sema-sdk、sema-settings-schema、sema-deploy、sema-model-catalog、sema-test。" width="100%">
</picture>

**怎么看图：** 请求从客户端（Clients）进来，先过信号（Signal），由它决定放行、询问还是拒绝。大脑（Brain）负责规划，在现场（Context）读写会话和记忆，经双手（Env）动手。工具（Tools）那一栏的仓库为各层服务。

<!-- repos-table:start -->

| 仓库 | 用途 | 交付物 | 状态 |
| --- | --- | --- | --- |
| **[sema](https://github.com/sema-agent/sema)** | **Sema Agent 的总入口：安装脚本、路线图和 issue 都在这里。** | **安装脚本** | **稳定** |
| [sema-cli](https://github.com/sema-agent/sema-cli) | `sema` 命令：在终端里运行的编码代理，会读代码、改文件、运行命令，按你定的规则办事。 | `@sema-agent/cli` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| [sema-core](https://github.com/sema-agent/sema-core) | 引擎：在你自己的程序里运行代理的 TypeScript 库，负责调用模型、运行工具，如此反复。 | `@sema-agent/core` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| [sema-server](https://github.com/sema-agent/sema-server) | 服务：把引擎放到 HTTP 接口后面，应用、脚本和整个团队都能用它运行代理任务。 | `@sema-agent/server` | 稳定 |
| [sema-sdk](https://github.com/sema-agent/sema-sdk) | 服务的 TypeScript 客户端：在你自己的后端里提交任务、跟进进度、答复审批请求。 | `@sema-agent/sdk` | 稳定 |
| [sema-client-core](https://github.com/sema-agent/sema-client-core) | 用来做聊天界面的库：把服务发来的事件变成消息、审批卡和界面更新。 | `@sema-agent/client-core` | 稳定 |
| [sema-settings-schema](https://github.com/sema-agent/sema-settings-schema) | 检查 Sema Agent 配置文件的库，在部署之前找出写错的地方。 | `@sema-agent/settings-schema` | 稳定 |
| [sema-connectors](https://github.com/sema-agent/sema-connectors) | 通过 MCP（Model Context Protocol，模型上下文协议，给代理接工具的标准方式）让代理用上 GitHub、Gitea 和浏览器。 | `@sema-agent/connectors` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| [sema-deploy](https://github.com/sema-agent/sema-deploy) | 给团队部署用的安装脚本，还不能用。目前请用服务包 `@sema-agent/server` 自带的安装器。 | Shell 脚本 | 预览 |
| [sema-web-admin](https://github.com/sema-agent/sema-web-admin) | 管理台：部署在自己机器上的网页，团队在这里管理模型、规则、成员和正在运行的服务。 | 容器镜像，要自己构建；还没有公开的镜像仓库 | 稳定 |
| [sema-web-client](https://github.com/sema-agent/sema-web-client) | 在浏览器里使用代理：发任务、看进展、答复审批请求。 | 网页应用，要从源码运行；还没有公开的构建包 | 预览 |
| [sema-desktop](https://github.com/sema-agent/sema-desktop) | macOS 和 Windows 的桌面应用：在窗口里给代理派活，自带本机引擎。 | 桌面应用，要从源码构建；还没有公开下载 | 预览 |
| [sema-computer-use](https://github.com/sema-agent/sema-computer-use) | 让代理在你电脑的桌面应用里看窗口、点击和输入的程序。 | 包含在桌面端里 | 预览 |
| [sema-model-catalog](https://github.com/sema-agent/sema-model-catalog) | 一个 JSON 文件，列出各家模型服务商的接口地址、协议和模型上限。 | 一个文件，`dist/catalog.json` | 稳定 |
| [sema-test](https://github.com/sema-agent/sema-test) | 像用户那样运行已发布的版本，再检查结果的测试和基准评测。 | 脚本，从源码运行 | 预览 |
| [sema-websearch](https://github.com/sema-agent/sema-websearch) | 给代理用的网页搜索和网页读取，跑在你自己的机器上，一个程序接多家搜索来源。 | 程序，要从源码构建；还没有公开下载 | 预览 |

稳定：已经发布，可以日常使用。预览：能用，但可能改动，或者还缺一部分。即将推出：还没有代码。

<!-- repos-table:end -->

## 参与

- [报告问题、提需求或提问](https://github.com/sema-agent/sema/issues/new/choose)。
- 写一个[连接器](https://sema-agent.com/zh/connectors/build-a-connector/)、[技能](https://sema-agent.com/zh/concepts/skills/)或[插件](https://sema-agent.com/zh/concepts/plugins/)，然后告诉我们。
- 提 pull request 之前请读[参与方式](./CONTRIBUTING.md#参与方式)和[行为准则](./CODE_OF_CONDUCT.md)。贡献代码需要签署贡献者许可协议（CLA），反馈问题和提建议不用签。
- 发现安全漏洞，请先读[安全策略](./SECURITY.md#sema-agent-安全策略)，不要在公开 issue 里写细节。

<a name="license"></a>

## 许可

Sema Agent 的多数包采用 Business Source License 1.1（BUSL-1.1）。源码可得。个人、教育、研究和其他非商业用途，可以直接用在生产环境。商业用途要用在生产环境，需要向 Sema Agent Limited 取得商业许可。每个版本在 2030-07-13 转为 Apache-2.0；首次公开发布满四年的日子更早的，从那天起转。

`@sema-agent/client-core` 和 `@sema-agent/agent-types` 是 MIT，连接器是 Apache-2.0。每个包以它自带的许可文件为准。本仓的 [LICENSE](./LICENSE) 是终端程序包的许可全文。

要谈商业许可，请发邮件到 <clayboby@outlook.com>。

---

<sub>Claude Code 和 Claude Fable 是 Anthropic 的产品。Sema Agent 是独立项目，与 Anthropic 没有隶属关系，也未获其背书。</sub>
