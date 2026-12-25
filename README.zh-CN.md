<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo.svg" alt="Sema" height="56">
</picture>

### 让 Agent 团队干活，信号握在你手里

[![npm 版本](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=17191d)](https://www.npmjs.com/package/@sema-agent/cli)
[![许可](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-17191d)](#license)

[官网](https://sema-agent.com/zh/) · [文档](https://sema-agent.com/zh/docs/) · [安装](#install) · [产品](#products) · [路线图](./ROADMAP.zh-CN.md) · [English](./README.md)

</div>

Sema 是一套装在你自己机器上的智能体系统。可以在终端里用，可以作为服务大规模运行，也可以嵌进你自己的产品。模型由你自己带。什么放行、什么先问、什么不许做，由你决定。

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
cd your-project
sema
```

1. **接上模型。** 向导会问接口地址、API 密钥和模型 ID。任何 OpenAI 兼容端点都行，Anthropic Messages API 也行。
2. **信任这个文件夹。** 光标一开始停在 “No, exit”。移到 “Yes, I trust this folder” 再按回车。
3. **说你要做什么。** 可以先问“这个项目是做什么的？”需要你批准时，Sema 会把这次调用摆出来等你答复。

写脚本或跑 CI 时用 `sema -p "总结最近一次提交"`，答完就退出。从 Claude Code 过来的话，`sema config sync` 会[复制你的设置、指令文件和技能](https://sema-agent.com/zh/guide/coming-from-claude-code/)。接下来看[快速开始](https://sema-agent.com/zh/guide/quickstart/)。

<a name="architecture"></a>

## 三个部分，各自都能单独上云

每个 agent harness 都有 Brain、Context、Env 这三部分。只有 Sema 的每一部分都能单独放到云上运行。同样三部分也能合回一台笔记本。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="在云上，Brain 是无状态副本，Context 存在 PostgreSQL 或 MySQL 里，Env 是 Kubernetes、E2B 或 SSH 上的沙箱。每次工具调用都先过信号：放行、先问、拒绝。在一台笔记本上，三部分分别是本机进程、本机文件和本机工作目录。" width="100%">
</picture>

| 部分 | 做什么 | 在一台笔记本上 | 在云上 |
|---|---|---|---|
| **大脑** Brain | 运行代理循环，调用你的模型 | 本机进程 | 无状态副本，任务多了就加副本 |
| **现场** Context | 保存会话、检查点和记忆 | 本机文件 | PostgreSQL，或兼容 MySQL 协议的数据库 |
| **双手** Env | 运行工具，读写文件 | 本机工作目录 | Kubernetes、E2B 或 SSH 主机上的沙箱 |

**信号** Signal 管着这三部分。工具动手之前，先由你的规则和权限模式给出答复：放行、先问或拒绝。Sema 这个名字来自希腊语 σῆμα，意思就是信号。

[跟着一次工具调用看架构 →](https://sema-agent.com/zh/architecture/)

## 能用它做什么

- **暂停和续跑。** 任务等审批或用完预算时以 `paused` 停下，等待期间不占进程。使用 SQL 存储时，任何一个服务副本都能从检查点接着跑。
- **带一支团队。** 把活交给[子代理](https://sema-agent.com/zh/concepts/subagents/)和[具名队友](https://sema-agent.com/zh/concepts/teams/)，写成[工作流](https://sema-agent.com/zh/concepts/workflows/)，或者通过 [A2A](https://sema-agent.com/zh/concepts/a2a/) 调用别的系统里的代理。
- **规矩只立一次。** 按工具、命令或路径写[权限规则](https://sema-agent.com/zh/concepts/permissions/)，从六种权限模式里选一种，再给每次运行设花费上限。
- **换模型，换环境。** 换其中一个，另一个不用动。不同角色可以用不同的[模型](https://sema-agent.com/zh/models/)。
- **记住学到的东西。** 指令文件、自动压缩、长期[记忆](https://sema-agent.com/zh/concepts/memory/)和可复用的[技能](https://sema-agent.com/zh/concepts/skills/)。
- **按需扩展。** 接入 [MCP](https://sema-agent.com/zh/concepts/mcp/) 服务器、[插件](https://sema-agent.com/zh/concepts/plugins/)、[钩子](https://sema-agent.com/zh/concepts/hooks/)和[扩展包（mods）](https://sema-agent.com/zh/concepts/mods/)。

<a name="products"></a>

## 产品家族

| 产品 | 是什么 | 怎么拿到 | 文档 |
|---|---|---|---|
| **终端** | `sema` 命令，终端里的编码智能体 | [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) ![版本](https://img.shields.io/npm/v/@sema-agent/cli?label=&color=17191d) | [终端](https://sema-agent.com/zh/cli/) |
| **引擎** | 以库交付的代理循环，嵌进你的产品 | [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) ![版本](https://img.shields.io/npm/v/@sema-agent/core?label=&color=17191d) | [引擎](https://sema-agent.com/zh/engine/) |
| **服务** | 通过 HTTP 和 SSE 提供引擎，给团队和业务系统用 | [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) ![版本](https://img.shields.io/npm/v/@sema-agent/server?label=&color=17191d) | [服务](https://sema-agent.com/zh/service/) · [部署](https://sema-agent.com/zh/deploy/) |
| **SDK** | 调用服务的 TypeScript 客户端，零运行时依赖 | [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) ![版本](https://img.shields.io/npm/v/@sema-agent/sdk?label=&color=17191d) | [SDK](https://sema-agent.com/zh/sdk/) |
| **连接器** | 通过 MCP 把 GitHub、Gitea 和浏览器变成代理的工具 | [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) ![版本](https://img.shields.io/npm/v/@sema-agent/connectors?label=&color=17191d) | [连接器](https://sema-agent.com/zh/connectors/) |
| **会话运行时** | Sema 各个客户端共用的会话逻辑，可以用它做自己的界面 | [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) ![版本](https://img.shields.io/npm/v/@sema-agent/client-core?label=&color=17191d) | [会话运行时](https://sema-agent.com/zh/runtime/) |
| **管理台** | 企业管理：模型、策略、成员、发布审批和网页会话 | 随服务自部署 | [管理台](https://sema-agent.com/zh/console/) |
| **桌面端** | 窗口里的 Sema，自带本机引擎 | 预览，暂无公开下载 | [桌面端](https://sema-agent.com/zh/apps/desktop/) |
| **操作电脑** | 让代理看屏幕、点击和输入 | 预览，由桌面端承载 | [操作电脑](https://sema-agent.com/zh/apps/computer-use/) |
| **网页搜索** | 在会话里用 Brave、Tavily 或自建的 SearXNG 搜索 | 终端里运行 `/websearch`。聚合多个来源的搜索[在计划中](./ROADMAP.zh-CN.md#网页搜索) | [网页搜索](https://sema-agent.com/zh/cli/web-search/) |

<details>
<summary><b>全部 npm 包</b></summary>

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
| [`@sema-agent/registry-core`](https://sema-agent.com/zh/packages/registry-core/) | 已弃用，请改用 `settings-schema` | BUSL-1.1 |

</details>

## 文档

| 我想 | 从这里开始 |
|---|---|
| 在终端里用 Sema | [快速开始](https://sema-agent.com/zh/guide/quickstart/) · [终端文档](https://sema-agent.com/zh/cli/) |
| 弄懂它怎么工作 | [架构](https://sema-agent.com/zh/architecture/) · [概念](https://sema-agent.com/zh/concepts/) |
| 在它上面开发 | [引擎](https://sema-agent.com/zh/engine/) · [SDK](https://sema-agent.com/zh/sdk/) · [会话运行时](https://sema-agent.com/zh/runtime/) |
| 给团队部署 | [部署](https://sema-agent.com/zh/deploy/) · [企业](https://sema-agent.com/zh/enterprise/) |
| 跨产品查一个功能 | [文档矩阵](https://sema-agent.com/zh/docs/) |

## 路线图

正在做的有：更清楚地看到代理团队的运行情况，兼容更多 Claude Code 插件，把个人、项目和组织的记忆分开。[路线图](./ROADMAP.zh-CN.md)按产品列出每一项和它的状态。

## 怎么做出来的

Agent 团队在人的指挥下写代码、测试、互审，由 Claude Fable 编排主导。据团队估算，每月用掉 1 万亿以上 token。做法随新模型和业界最新研究一起往前走。[看数字和量法](https://sema-agent.com/zh/numbers/)。

## 参与

- [报告问题、提需求或提问](https://github.com/sema-agent/sema/issues/new/choose)。
- 写一个[连接器](https://sema-agent.com/zh/connectors/build-a-connector/)、[技能](https://sema-agent.com/zh/concepts/skills/)或[插件](https://sema-agent.com/zh/concepts/plugins/)，然后告诉我们。
- 提 pull request 之前请读[参与方式](./CONTRIBUTING.md#参与方式)和[行为准则](./CODE_OF_CONDUCT.md)。
- 安全漏洞请私下报告，办法见[安全策略](./SECURITY.md#安全策略)。

<!-- TODO(maintainers): add the community channel (chat or forum) here once it exists. -->

<a name="license"></a>

## 许可

Sema 是源码可得（source-available）软件。多数包采用 Business Source License 1.1：个人、教育、研究和其他非商业用途免费，包括用在生产上；商用生产需要商业授权。2030-07-13 起，代码转为 Apache-2.0。

`@sema-agent/client-core` 和 `@sema-agent/agent-types` 是 MIT，连接器是 Apache-2.0。每个包以它自带的许可文件为准。本仓的 [LICENSE](./LICENSE) 是终端那个包的许可全文。

<!-- TODO(maintainers): publish a contact address for commercial licensing and replace the sentence below. -->
要谈商业授权，请开一个[提问 issue](https://github.com/sema-agent/sema/issues/new/choose) 说明来意，不要写保密内容。

---

<sub>Claude Code 和 Claude Fable 是 Anthropic 的产品。Sema 是独立项目，与 Anthropic 没有隶属关系，也未获其背书。</sub>
