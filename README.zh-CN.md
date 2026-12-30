<div align="center">

<h1>
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
    <img src="assets/logo.svg" alt="Sema Agent" width="329" height="48">
  </picture>
</h1>

### 模型你有了，缺的是操作系统。

[npm 包](https://www.npmjs.com/package/@sema-agent/cli) · [Node.js 22.19 以上的 22.x，或 24 以上](#install) · [BUSL-1.1，源码可得](#license)

[官网](https://sema-agent.com/zh/) · [文档](https://sema-agent.com/zh/docs/) · [安装](#install) · [扩展](#extend) · [产品](#products) · [仓库](#相关仓库) · [路线图](./ROADMAP.zh-CN.md) · [English](./README.md)

</div>

Sema Agent 是一整套装在你自己机器上的 Agent 系统：Claude Code 的手感，任何模型，一个人带一支 Agent 团队。终端里直接用，服务里成批跑，也能嵌进你自己的产品。

- **一样能干，账单你定。** 同一个模型、同一套公开题，[和 Claude Code 同一档](https://sema-agent.com/zh/numbers/#bench)。接哪家模型你挑。填好单价，[每次最多花多少你封顶](https://sema-agent.com/zh/cli/costs/)。
- **号可以被封，活不能断。** 限流、报错、模型下架，配好[回退链](https://sema-agent.com/zh/models/fallback-and-roles/)，自动换下一家。号被封了，敲 `/model` 换一家，还是这场会话，接着干。
- **不用重学。** 退出 `claude`，敲 `sema`。CLAUDE.md、规则、技能、命令、子代理、MCP 直接读；权限、钩子和快捷键，[一条命令同步](https://sema-agent.com/zh/cli/migrate-from-claude-code/)；仓库里的那一份，加 `--project` 再跑一次。
- **停得下，接得上。** 审批等一晚上也不要紧。服务接上 SQL 库，[你的哪一台服务器](https://sema-agent.com/zh/service/scaling/)都能从停下的那一步接着干。
- **不打小报告。** 没有遥测，也没有打开它的开关。每一种会发出去的请求，[都列在一页上](https://sema-agent.com/zh/security/data-flow/overview/)。

手脑分离、全编排、Claude Code 手感照旧：[这三件，七家里同时做到的，只有一家](https://sema-agent.com/zh/compare/#arena)。

这个仓库放安装脚本、路线图和 issue。产品的 Git 仓库还没公开。今天能读的是 npm 包，[先从引擎读起](#相关仓库)。

<a name="install"></a>

## 安装

这里装的是终端程序，也就是 `sema` 命令。你还需要一个能用的模型：某家厂商的 API 密钥，或者公司网关、本机服务（例如 Ollama）的地址。Sema 不带密钥，也没有默认模型。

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

脚本把程序装进你的用户目录，不用 sudo，不动系统的 Node.js。机器上没有合用的 Node.js 时，脚本会另外下载一份，只给 Sema 用。脚本默认不改你的 `PATH`：Sema 的目录不在里面时，它会告诉你该加什么。想让它替你加，用 `--modify-path`，Windows 上是 `-ModifyPath`。

想先看安装计划，用下面的命令。它不写文件、不装东西，只向 npm 源查一下版本。macOS 和 Linux：

```sh
curl -fsSL https://sema-agent.com/install.sh | sh -s -- --dry-run
```

Windows：

```powershell
& ([scriptblock]::Create((irm https://sema-agent.com/install.ps1))) -DryRun
```

**完整装过、实测通过的系统：** macOS（Apple 芯片）、Windows 11（x64，Windows PowerShell 5.1）和 Debian 13。脚本也写了对 Intel Mac、Windows on ARM、PowerShell 7 和其他 glibc 发行版的支持，这几种还没有完整装过。在 Windows 上，Sema 要有 [Git for Windows](https://git-scm.com/downloads/win) 才能运行命令；没有它，仍然能对话、能读写文件。

运行 `sema --version` 可以确认装好了。全部选项见[安装页](https://sema-agent.com/zh/install/)。

## 30 秒上手

安装脚本要是已经替你启动了 `sema onboard`，把向导走完，跳过第一行。`sema onboard` 接上模型，只需做一次。后两条在你的项目里启动 Sema。请一条一条运行，把 `your-project` 换成你自己的目录：

```sh
sema onboard
cd your-project
sema
```

1. **用 `sema onboard` 设置。** [设置向导](https://sema-agent.com/zh/cli/setup-wizard/)会接上你的模型：选一家厂商、粘贴 API 密钥、选中模型，或者填任何 OpenAI 兼容端点、Anthropic Messages API 端点。看到 `✓ ok` 就是模型答复了。其余步骤都可以直接按回车。向导走完会在当前目录启动 Sema。如果这里不是你的项目，选 “No, exit”，再接着运行下一条命令。
2. **信任这个文件夹。** 光标一开始停在 “No, exit”。移到 “Yes, I trust this folder” 再按回车。
3. **说你要做什么。** 可以先问“这个项目是做什么的？”Sema 会读取需要的文件，然后回答。输入 `/exit` 退出，以后用 `sema -c` 接着聊。

默认情况下，需要你批准的操作会先交给一个分类模型判断：它判断为安全的直接运行，判断为危险的拦下，判断不了的再来问你。它也会判错。想每次都自己批，用 `sema --permission-mode default` 启动。哪里不对，就运行 `sema doctor`。

在脚本或自动构建（CI）里用 `sema -p "总结最近一次提交"`，答完就退出。从 Claude Code 过来的话，`sema config sync` 会[复制你的设置、指令文件和技能](https://sema-agent.com/zh/cli/migrate-from-claude-code/)。以后换模型用 `sema model`，改其他配置用 `sema config`。接下来看[快速开始](https://sema-agent.com/zh/cli/quickstart/)。

<a name="architecture"></a>

## 手脑分离，现场留在中间

多数 Agent 把模型、会话和干活的机器绑在同一个进程里，换哪一样都得从头来。Sema 把它拆成三段：大脑（Brain）、现场（Context）和双手（Env）。模型和双手随时能换，大脑和现场由你保管。每一段都能单独上云，也可以全部装回一台笔记本。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="在云上，Brain 是无状态副本，Context 存在 PostgreSQL 或 MySQL 里，Env 是 Kubernetes、E2B 或 SSH 上的沙箱。每次工具调用都先过信号：放行、询问或拒绝。在一台笔记本上，三部分分别是本机进程、本机文件和本机工作目录。" width="100%">
</picture>

| 部分 | 做什么 | 在一台笔记本上 | 在云上 |
|---|---|---|---|
| **大脑** Brain | 运行 Agent 循环：调用你的模型，运行它要用的工具，如此反复 | 本机进程 | 无状态副本，任务多了就加副本 |
| **现场** Context | 保存会话、记忆，以及暂停的任务续跑要用的检查点 | 本机文件 | PostgreSQL，或兼容 MySQL 协议的数据库 |
| **双手** Env | 运行工具，读写文件 | 本机工作目录 | Kubernetes、E2B（托管沙箱服务）或 SSH 主机上的沙箱 |

**信号** Signal 管着这三部分。工具运行之前，信号会拿这次调用对照你的规则和权限模式，结果只有三种：放行、询问你，或者拒绝。Sema Agent 里的 Sema 来自希腊语 σῆμα，意思就是信号。

[跟着一次工具调用看架构 →](https://sema-agent.com/zh/architecture/)

## 能用它做什么

- **停得下，接得上。** 任务要等你审批、等你回话时会停下，状态是 `paused`。也可以设成用完[预算](https://sema-agent.com/zh/concepts/budgets/)时暂停，而不是失败。服务把状态存进 SQL 数据库时，换一台服务器也能从停下的那一步接着干。
- **带一支团队。** 把一件事交给[子代理](https://sema-agent.com/zh/concepts/subagents/)，让几个有名字的[队友](https://sema-agent.com/zh/concepts/teams/)互相发消息协作，把步骤写成[工作流](https://sema-agent.com/zh/concepts/workflows/)，或者通过 [A2A](https://sema-agent.com/zh/concepts/a2a/)（Agent2Agent）调用别的系统里的 Agent。在终端里，工作流和 A2A 还处于预览阶段。
- **规矩只立一次。** 按工具、命令或路径写[权限规则](https://sema-agent.com/zh/concepts/permissions/)，从六种[权限模式](https://sema-agent.com/zh/cli/permission-modes/)里选一种，再给每次运行设上限，按金额或按 token 都行。
- **换模型，换环境。** 换其中一个，另一个不用动。不同角色可以用不同的[模型](https://sema-agent.com/zh/models/)。
- **记住学到的东西。** 指令文件、长对话自动压缩、长期[记忆](https://sema-agent.com/zh/concepts/memory/)和可复用的[技能](https://sema-agent.com/zh/concepts/skills/)。

<a name="extend"></a>

## 按需扩展

扩展包（mods）改变任务的执行过程。装配代码是你围绕引擎写的程序，用来替换它的部件。协议与接口把 Sema 接进你已有的系统。现在共有 [845 个扩展点](https://sema-agent.com/zh/extend/overview/)，包括已发布的和预览中的。从够用的最低一级开始：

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
| **终端** | `sema` 命令，终端里的编码 Agent | 稳定 | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) | [终端](https://sema-agent.com/zh/cli/) |
| **桌面端** | 窗口里的 Sema，自带本机引擎 | 预览 | 暂无公开下载 | [桌面端](https://sema-agent.com/zh/apps/desktop/) |
| **管理台** | 集中管理团队权限、模型、策略和引擎 | 稳定 | 自部署，还没有公开的镜像 | [管理台](https://sema-agent.com/zh/console/) |
| **引擎** | 把 Agent 循环做成库，嵌进你自己的程序 | 稳定 | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) | [引擎](https://sema-agent.com/zh/engine/) |
| **服务** | 通过 HTTP 和服务器推送事件（SSE）提供引擎，以无状态副本运行 | 稳定 | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) | [服务](https://sema-agent.com/zh/service/) |
| **SDK** | 调用服务的 TypeScript 客户端，零运行时依赖 | 稳定 | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) | [SDK](https://sema-agent.com/zh/sdk/) |
| **会话运行时** | Sema 各个客户端共用的会话逻辑：对话记录和可操作的审批卡 | Beta | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) | [会话运行时](https://sema-agent.com/zh/runtime/) |
| **连接器** | 通过 MCP 把 GitHub、Gitea 和浏览器变成 Agent 的工具 | 稳定 | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) | [连接器](https://sema-agent.com/zh/connectors/) |
| **操作电脑** | 让 Agent 在桌面应用里点击和输入 | 预览 | 包含在桌面端里 | [操作电脑](https://sema-agent.com/zh/apps/computer-use/) |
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
| [`@sema-agent/connector-browser`](https://sema-agent.com/zh/packages/connector-browser/) | 给 Agent 一个隔离的无界面浏览器 | Apache-2.0 |
| [`@sema-agent/connectors-contract`](https://sema-agent.com/zh/packages/connectors-contract/) | 按带类型的数据格式（schema）写连接器 | Apache-2.0 |
| [`@sema-agent/core-stores-sql`](https://sema-agent.com/zh/packages/core-stores-sql/) | 把引擎的状态存进 PostgreSQL 或 MySQL | BUSL-1.1 |
| [`@sema-agent/tool-batch-summaries`](https://sema-agent.com/zh/packages/tool-batch-summaries/) | 用一句话总结每批工具调用 | BUSL-1.1 |
| [`@sema-agent/memory-control-plane-conformance`](https://sema-agent.com/zh/packages/memory-control-plane-conformance/) | 检验自己写的记忆存储 | BUSL-1.1 |
| [`@sema-agent/settings-schema`](https://sema-agent.com/zh/packages/settings-schema/) | 校验配置文件 | BUSL-1.1 |
| [`@sema-agent/primitives`](https://sema-agent.com/zh/packages/primitives/) | 检测并遮盖密钥等敏感信息，检查工具名 | BUSL-1.1 |
| [`@sema-agent/mods-kernel`](https://sema-agent.com/zh/packages/mods-kernel/) | 查扩展包的事件和注册规则 | BUSL-1.1 |
| [`@sema-agent/agent-types`](https://sema-agent.com/zh/packages/agent-types/) | 只用 Agent SDK 的类型，不带运行时 | MIT |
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

这套系统是前沿模型造出来的：Claude Fable 协调与设计，Claude Opus 执行，Codex 与 Gemini 多源复审。我们定方向、写任务、立规矩、批关键的一步。最多的时候，500 多个 Agent 同时开工（团队自报）。据团队估算，每月用掉 1 万亿以上 token。有了新模型和新研究，做法也跟着改进。[看数字和统计方法](https://sema-agent.com/zh/numbers/)。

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

最后一条正常退出，并且 `"$HOME/sema-test/bin/sema" --version` 打印出版本号，就是通过。成功提示用哪种语言，跟着你的终端走。用完删掉 `~/sema-test`。本仓没有自动化测试。两个脚本的写法要求见[参与方式](./CONTRIBUTING.md#参与方式)。

## 相关仓库

每个产品在自己的 Git 仓库里开发。本仓 `sema` 是总入口，也是今天唯一公开的一个，所以下面的其他仓名没有链接。

今天能读的是 npm 包。先读引擎 `@sema-agent/core`：没压缩，一件事一个文件。下载、拆开就能读：

```sh
npm pack @sema-agent/core
tar -xzf sema-agent-core-*.tgz
```

文件在拆出来的 `package` 目录里。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/brand/map-dark.svg">
  <img src="assets/brand/map-light.svg" alt="系统图，画着 15 个产品仓库，都还没有公开。客户端：sema-cli、sema-client-core、sema-web-client、sema-desktop。信号：sema-web-admin。大脑：sema-core、sema-server。现场：它的存储随 sema-core 提供。双手：sema-connectors、sema-computer-use，以及规划中的 sema-websearch。工具：sema-sdk、sema-settings-schema、sema-deploy、sema-model-catalog、sema-test。" width="100%">
</picture>

**怎么看图：** 请求从客户端（Clients）进来，先过信号（Signal），由它决定放行、询问还是拒绝。大脑（Brain）负责规划，在现场（Context）读写会话和记忆，经双手（Env）动手。工具（Tools）那一栏的仓库为各层服务。

<!-- repos-table:start -->

| 仓库 | 用途 | 怎么拿到 | 状态 |
| --- | --- | --- | --- |
| **[sema](https://github.com/sema-agent/sema)** | **Sema Agent 的总入口：安装脚本、路线图和 issue 都在这里。** | **就是本仓** | **稳定** |
| sema-cli | `sema` 命令：在终端里运行的编码 Agent，会读代码、改文件、运行命令，按你定的规则办事。 | `@sema-agent/cli` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| sema-core | 引擎：在你自己的程序里运行 Agent 的 TypeScript 库，负责调用模型、运行工具，如此反复。 | `@sema-agent/core` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| sema-server | 服务：把引擎放到 HTTP 接口后面，应用、脚本和整个团队都能用它运行 Agent 任务。 | `@sema-agent/server` | 稳定 |
| sema-sdk | 服务的 TypeScript 客户端：在你自己的后端里提交任务、跟进进度、答复审批请求。 | `@sema-agent/sdk` | 稳定 |
| sema-client-core | 用来做聊天界面的库：把服务发来的事件变成消息、审批卡和界面更新。 | `@sema-agent/client-core` | Beta |
| sema-settings-schema | 检查 Sema Agent 配置文件的库，在部署之前找出写错的地方。 | `@sema-agent/settings-schema` | 稳定 |
| sema-connectors | 通过 MCP（Model Context Protocol，模型上下文协议，给 Agent 接工具的标准方式）让 Agent 用上 GitHub、Gitea 和浏览器。 | `@sema-agent/connectors` 及其[配套包](https://sema-agent.com/zh/packages/) | 稳定 |
| sema-deploy | 给团队部署用的安装脚本，还不能用。目前请用服务包 `@sema-agent/server` 自带的安装器。 | 暂时拿不到 | 预览 |
| sema-web-admin | 管理台：部署在自己机器上的网页，团队在这里管理模型、规则、成员和正在运行的服务。 | 还没有公开的镜像 | 稳定 |
| sema-web-client | 在浏览器里使用 Agent：发任务、看进展、答复审批请求。 | 还没有公开的构建包 | 预览 |
| sema-desktop | macOS 和 Windows 的桌面应用：在窗口里给 Agent 派活，自带本机引擎。 | 还没有公开下载 | 预览 |
| sema-computer-use | 让 Agent 在你电脑的桌面应用里看窗口、点击和输入的程序。 | 包含在桌面端里 | 预览 |
| sema-model-catalog | 一个 JSON 文件，列出各家模型服务商的接口地址、协议和模型上限。 | 还没有单独的下载，见[模型文档](https://sema-agent.com/zh/models/) | 稳定 |
| sema-test | 像用户那样运行已发布的版本，再检查结果的测试和基准评测。 | 还没有公开下载 | 预览 |
| sema-websearch | 给 Agent 用的网页搜索和网页读取，跑在你自己的机器上，一个程序接多家搜索来源。 | 还没有公开下载 | 预览 |

稳定：已经发布，可以日常使用。Beta：已发布可用，但在稳定版发布前，接口仍可能变动。预览：能用，但可能改动，或者还缺一部分。即将推出：还没有代码。

<!-- repos-table:end -->

## 参与

- 报告问题、提需求或提问：发邮件到 <hello@sema-agent.com>。这里的 issue 还没有开放。
- 写一个[连接器](https://sema-agent.com/zh/connectors/build-a-connector/)、[技能](https://sema-agent.com/zh/concepts/skills/)或[插件](https://sema-agent.com/zh/concepts/plugins/)，然后告诉我们。
- 提 pull request 之前请读[参与方式](./CONTRIBUTING.md#参与方式)和[行为准则](./CODE_OF_CONDUCT.md)。贡献代码需要签署贡献者许可协议（CLA），协议正文还没公布。公布之前，请先反馈问题和提建议，这两样不用签。
- 发现安全漏洞，请先读[安全策略](./SECURITY.md#sema-agent-安全策略)，不要在公开 issue 里写细节。

<a name="license"></a>

## 许可

Sema Agent 的多数包采用 Business Source License 1.1（BUSL-1.1）。源码可得。自己用、在公司里用、接外包用（一个人或一家公司都算），都免费。只有把 Sema Agent 本身做进产品交给客户，或者拿它对外开托管服务，才需要向 Sema Agent Limited 取得商用授权。各包里的许可证正文下一版同步；在那之前，使用范围以[官网许可页](https://sema-agent.com/zh/license/)为准。这个范围对所有已发布的版本都有效。已经按 BUSL-1.1 发布的每个版本，最晚 2030-07-13 转为 Apache-2.0。以后的新版写它自己的日期。

`@sema-agent/client-core` 和 `@sema-agent/agent-types` 是 MIT，连接器是 Apache-2.0。每个包用的是哪一种许可，看它 package.json 里的 license 一栏；BUSL-1.1 的包还带着许可证正文和转换日期。本仓的 [LICENSE](./LICENSE) 是终端程序包的许可全文。

要谈商用授权，请发邮件到 <license@sema-agent.com>。

---

<sub>Claude Code 是 Anthropic 的产品。Sema Agent 是独立项目，与 Anthropic 没有隶属关系，也未获其背书。</sub>
