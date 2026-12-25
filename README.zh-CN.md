<div align="center">

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/logo-dark.svg">
  <img src="assets/logo.svg" alt="Sema" height="72">
</picture>

### 让 Agent 团队干活，信号握在你手里

[![npm 版本](https://img.shields.io/npm/v/@sema-agent/cli?label=%40sema-agent%2Fcli&color=0B7D56)](https://www.npmjs.com/package/@sema-agent/cli)
[![node](https://img.shields.io/node/v/@sema-agent/cli?color=3D4A44)](https://www.npmjs.com/package/@sema-agent/cli)
[![许可](https://img.shields.io/badge/license-BUSL--1.1%20%C2%B7%20source--available-9A5B00)](#license)

[安装](#install) · [架构](#architecture) · [包与状态](#packages) · [数字](#numbers) · [许可](#license) · [路线图](./ROADMAP.md) · [English](./README.md)

</div>

---

Sema 是一套可以装在自己机器上的智能体系统。终端里直接用，服务里成批跑，也能把引擎嵌进你自己的产品。模型你自己带。什么放行、什么先问、什么不许做，你说了算。任务能停，能换台机器接着跑。

Sema 这个词在希腊语里就是信号（σῆμα），semaphore 和 semantic 都从它来。Agent 每次动手前都要过一根信号机，信号由你打。

<a name="install"></a>

## 一行装好

macOS 和 Linux：

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh | sh
```

Windows，PowerShell 5 以上：

```powershell
irm https://raw.githubusercontent.com/sema-agent/sema/main/install.ps1 | iex
```

npm，前提是机器上已有 Node.js 22.19 以上的 22.x，或 24 以上：

```sh
npm install -g @sema-agent/cli
```

脚本把程序装进 `~/.sema`（Windows 是 `%LOCALAPPDATA%\Sema`）。不用 sudo，不动系统的 Node.js 和全局 npm 包，不加 `--modify-path` 就不改 shell 配置。机器上没有合用的 Node.js 时，它下载官方发行包，校验 sha256 之后解到自己的目录里。除了这些下载，它不向任何地方发东西。

可以先读再跑。整个脚本包在一个函数里，最后一行才调用，下载中途断掉时半截脚本什么也不会执行。

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh -o install.sh
less install.sh
sh install.sh --dry-run     # 只打印计划，磁盘一个字节都不写
sh install.sh
```

| 开关 | 作用 |
|---|---|
| `--dry-run` | 只打印安装计划和将要执行的命令 |
| `--region=cn` | 用 npmmirror 的 npm 镜像和 Node.js 镜像；缺省 `auto` 会探测后自己选 |
| `--version <x>` | 装指定版本 |
| `--uninstall` | 删除程序；`~/.sema` 里的配置和会话保留 |
| `--help` | 列出全部开关和环境变量 |

实测过的范围：`install.sh` 在 macOS arm64 上跑通。Linux x64、arm64（glibc）走同一段代码；Alpine 和 Termux 要自备 Node.js 再加 `--use-system-node`。`install.ps1` 照着 shell 脚本写成，还没有在真的 Windows 机器上跑过，请先加 `-DryRun` 看计划，再[把结果告诉我们](https://github.com/sema-agent/sema/issues/new/choose)。Windows 上 Bash 工具需要 Git for Windows。

## 装完三步

1. **运行 `sema`。** 首次启动会进向导。选语言和主题，然后接上你自己的模型，要模型 ID、base URL、API key 三样。任何 OpenAI 兼容端点都行，Anthropic Messages API 也行。Sema 不带密钥，也没有默认模型。
2. **信任这个目录。** Sema 会问能不能在当前目录里干活。这一屏默认选中的是退出，要先把焦点移到信任那一项再回车。
3. **交给它一件事。** 直接打字说要做什么。它要改文件或跑命令时，会把请求摆出来等你答复。写脚本或接管道时用 `sema -p "你的提示"`，跑一次就退出。

`sema doctor` 会打印版本、安装路径和没通过的检查。从 Claude Code 过来的话，`sema import` 能把数据带过来；指令文件（`CLAUDE.md`）、设置文件、插件和 hooks，Sema 读的是同一套。

<a name="architecture"></a>

## 一个 Agent，拆成四件

今天最能打的那几套 agent harness 是租来的。模型、循环、会话记录、控制面都在别人手里。Sema 把同一个级别的 harness 做成你装得走的软件，四件里的每一件都能拆下来换掉。

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="assets/architecture-dark.svg">
  <img src="assets/architecture.svg" alt="一个 Agent 拆成四件。大脑（你的模型）提出一次工具调用，信号机裁决放行、先问或拒绝，放行的动作交给双手，也就是你选的执行环境。会话是贯穿底部的一条线，每一步都记在外部存储里。" width="100%">
</picture>

图里的字是英文，对照如下。上面一排从左到右是大脑、信号、双手。大脑提出工具调用，信号机裁决，放行的才交给双手去做。底下那条线是会话，三件事的每一步都记在这条线上。右下角是任务的四种结局。

| 部件 | 它是什么 | 在 Sema 里 |
|---|---|---|
| **大脑** Brain | 会想的那部分 | 模型是注入的。任何 OpenAI 兼容端点或 Anthropic Messages API 都能接，带回退链和模型角色。不带密钥，没有默认模型。 |
| **双手** Hands（Env） | 会做的那部分 | 执行环境可换，有 `host`、`local-docker`、`e2b`、`k8s`、`ssh`，还有接真手机的 `adb`。 |
| **会话** Session | 记下来的那部分 | 事件、检查点、审批、记忆都落在外部存储里，可以是文件，也可以是你自己的 SQL 库。进程可以死，会话还在。 |
| **信号** Signal | 管着的那部分 | 每次动手前先过闸，闸只有三种回答，放行、先问、拒绝。规则加六档权限模式来定。预算上限也是一种信号。 |

## 拆开之后，能停、能续、能换、能扩

- **能停。** 任务在审批、预算上限、检查点处停下，结局写成 `paused`，带着续跑的凭证。停着的任务不占任何进程。
- **能续。** 换个进程、换个副本、换台机器，从同一个检查点接着跑。服务端要用 SQL 存储才成立。
- **能换。** 换模型，换执行环境，别的不用动。
- **能扩。** 用 SQL 存储时服务副本没有状态，想开几个开几个，任何副本都能接任何会话。

任务的结局只有四种，`completed`、`failed`、`blocked`、`paused`，没有第五种。

## 往上叠，编排四层

一个 Agent 不够用的时候，往上加一层。

1. **子代理。** 一次任务之内，把一段活交给另一个上下文干净的代理。它交回报告，花费并进父任务。*已有。*
2. **队友。** 有名字、有收件箱的代理。它们共用一张任务清单，互相发消息。*已有。*
3. **工作流。** 确定的流程，带运行记录。中途失败的从断点续，做完的成员不重跑，整棵树共用一只花费上限。*已有；续跑限原会话。*
4. **对端。** 别的系统、别的公司的代理，走 A2A，像找同事一样调用。*已有；接收外来 A2A 缺省关闭。*

四层之外还有旁观代理。它不干活，只看着正在跑的代理，发现跑偏就提醒一句。它在引擎里以库接口提供。

*正在做的：* 让一队代理的运行看得清楚，谁在做、做到哪、花了多少。多代理跑到一半遇到重启，整队完整续跑今天还做不到。

## 往深记，记忆五层

1. **眼前。** 这一轮的上下文窗口。*已有。*
2. **这一场。** 会话记录。窗口快满时自动压缩，长任务不丢线索。*已有。*
3. **规矩。** 指令文件，有项目的、你个人的、组织下发的，比如 `CLAUDE.md` 和 `AGENTS.md`。*已有。*
4. **长久。** 记忆引擎，按作用域存取，后端可换。模型自己能搜、能写。*已有。*
5. **本事。** 做顺手的事沉淀成技能，下次复用。模型可以提议新技能，人审过才生效。*已有；提议是引擎接口。*

*正在做的：* 完整的作用域分层（组织、个人、项目），每条记忆有出处，能纠正，能删除。跨设备同步已经有，但缺省关着，因为已知在某些情况下会丢记忆。这条限制登记为 `KL0962`。

<a name="packages"></a>

## 今天就能装的包

下面这些都在公开的 npm 仓库里。版本一栏是从 npm 现读的。

| 包 | 是什么 | 许可 | 版本 | 状态 |
|---|---|---|---|---|
| [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) | 终端，命令是 `sema`。交互界面、斜杠命令、权限模式、子代理、后台任务、工作流、插件 | BUSL-1.1 | ![版本](https://img.shields.io/npm/v/@sema-agent/cli?label=) | 已发布 |
| [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) | 引擎，以库交付。循环、工具、MCP、记忆、压缩、检查点、多代理、工作流、安全闸 | BUSL-1.1 | ![版本](https://img.shields.io/npm/v/@sema-agent/core?label=) | 已发布 |
| [`@sema-agent/server`](https://www.npmjs.com/package/@sema-agent/server) | 服务，把引擎接成 HTTP 和 SSE。无状态副本，状态放外部 SQL，六种执行车道 | BUSL-1.1 | ![版本](https://img.shields.io/npm/v/@sema-agent/server?label=) | npm 包已发布；容器镜像暂停发布 |
| [`@sema-agent/sdk`](https://www.npmjs.com/package/@sema-agent/sdk) | 调用服务的 TypeScript 客户端，零运行时依赖 | BUSL-1.1 | ![版本](https://img.shields.io/npm/v/@sema-agent/sdk?label=) | 已发布 |
| [`@sema-agent/connectors`](https://www.npmjs.com/package/@sema-agent/connectors) | MCP 连接器与启动器。现有三只：[GitHub](https://www.npmjs.com/package/@sema-agent/connector-github)、[Gitea](https://www.npmjs.com/package/@sema-agent/connector-gitea)、[浏览器](https://www.npmjs.com/package/@sema-agent/connector-browser) | Apache-2.0 | ![版本](https://img.shields.io/npm/v/@sema-agent/connectors?label=) | 已发布 |
| [`@sema-agent/client-core`](https://www.npmjs.com/package/@sema-agent/client-core) | 终端、网页、桌面三端共用的会话运行时 | MIT | ![版本](https://img.shields.io/npm/v/@sema-agent/client-core?label=) | 已发布 |

`@sema-agent` 名下一共 20 只包，其余是配套件，比如配置契约、基础类型、连接器契约。

不在 npm 上的：

| 产品 | 是什么 | 状态 |
|---|---|---|
| 管理台 | 自己部署的网页控制台，有配置中心、舰队编排、登录授权、网页会话 | 随自部署安装器装；没有公开演示地址 |
| 自部署安装器（`sema-up`） | 在单机 Docker 或 Kubernetes 上装全栈，随 server 包发 | 它依赖的容器镜像有一部分暂停发布，今天从零装不到底 |
| 桌面端 | 与网页共用一套会话界面的桌面应用 | **预览**，没有公开下载 |
| 操作电脑 | 让代理看屏幕、点击、输入，支持 macOS、Windows、Linux，由桌面端承载 | **预览** |

<a name="numbers"></a>

## 数字，谁都能复核

2026-12-25 量自公开的 npm 仓库。日期按北京时间（UTC+8）算。

| | |
|---:|---|
| **2,324** | 个版本，发在 `@sema-agent` 名下的 20 只包里 |
| **166** | 天，从 2026-07-13 首次发布到量取当天，首尾都算 |
| **118** | 天连续每天都有发布，到量取当天没有断 |

平均每天 14 个版本，166 天里有 165 天发过版。这里数的是版本，比发布的次数多，因为引擎的几只包用同一个版本号一起发。其中 390 个是预发布版。

查一只包：

```sh
npm view @sema-agent/core time --json     # 每个版本和它的发布时间
```

<details>
<summary>自己把三个数重量一遍（Node.js 22 以上，不装任何依赖）</summary>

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

晚于量取日再跑，数只会更大。

</details>

## 做不到的，先登记在册

Sema 自带一本已知限制的清单。每一条写明现象、什么情况下触发、怎么绕过、为什么还没修。

```sh
sema known-limits              # 整张清单
sema known-limits KL0962       # 看一条
sema known-limits --json       # 给脚本用
```

比如 `KL0962`，标题是 Memory sync can lose memories, so it stays off until you confirm it，意思是记忆同步会丢记忆，所以在你确认之前一直关着。2026-12-25 当天的最新版里登记了 950 条。数一数你装的那一版：

```sh
sema known-limits --json | node -p "JSON.parse(require('fs').readFileSync(0, 'utf8')).count"
```

<a name="license"></a>

## 今天源码可得，到期转 Apache-2.0

- **多数包是 BUSL-1.1。** Business Source License 属于源码可得（source-available）许可，不属于开源许可，本项目也不自称开源。
- **免费**用于个人、教育、研究和其他非商业用途，包括用在生产上。
- **商用生产需要商业授权。**
- **2030-07-13** 起，BUSL-1.1 的代码自动转为 Apache-2.0。
- **连接器是 Apache-2.0**，**`@sema-agent/client-core` 是 MIT**，现在就是。

每只包以它自带的许可文件为准，`npm view @sema-agent/<包名> license` 能查到是哪一种。本仓的 [LICENSE](./LICENSE) 是终端那只包的 BUSL-1.1 全文。

<!-- TODO(属主)：公布商业授权的联系地址后，替换下面这句话。 -->
要谈商业授权，请开一个[提问 issue](https://github.com/sema-agent/sema/issues/new/choose)，只写想谈授权即可。联系地址公布后会替换这句话。

## 今天公开了什么，还没公开什么

今天公开的：

- 上表里的 npm 包。任何人都能安装、查看包里的内容，并按所写的许可运行。
- 本仓，有安装脚本、路线图和 issue。
- 终端手册。它随包发布，也能在线读，见[文档](#docs)。
- 模型目录数据，在 [sema-agent/sema-model-catalog](https://github.com/sema-agent/sema-model-catalog)。

今天还没公开的：

- 各产品的源码仓。它们是私有的。
- 服务的容器镜像。已暂停发布，现有的标签是旧版。
- 管理台和网页端。没有公开的安装方式，也没有公开演示。
- 桌面端和操作电脑。都是预览，没有公开下载。
- 文档站。地址还没有公布。

以上任何一项有变化，会在本仓宣布。这里不给日期。

## 怎么参与

- **报 bug、提需求。** 用 [issue 模板](https://github.com/sema-agent/sema/issues/new/choose)。先跑一下 `sema known-limits`，你碰到的那件事可能已经登记在册，还带着绕法。
- **写连接器。** 连接器是 MCP 服务，许可是 Apache-2.0。契约在 [`@sema-agent/connectors-contract`](https://www.npmjs.com/package/@sema-agent/connectors-contract) 这只包里。
- **写技能。** 技能是 `.sema/skills` 下的一个目录，教代理一种做法。
- **写插件和扩展包。** 插件用 `.claude-plugin/plugin.json` 那种目录结构，可以从市场、Git 仓库或本地目录安装。扩展包（mod）订阅引擎的事件，写法见手册的 [Mods and extensions](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/mods-and-extensions.md) 一页。扩展包会执行代码，只装你信得过的。
- **试用后说一声。** 哪里好用、哪里不行、接的是哪个模型，几句话就有用。用提问模板就行。

细节在 [CONTRIBUTING.md](./CONTRIBUTING.md)。报告安全漏洞的办法在 [SECURITY.md](./SECURITY.md)。

<!-- TODO(属主)：社区渠道（群或论坛）有了之后写在这里。 -->

<a name="docs"></a>

## 文档

<!-- TODO(属主)：文档站地址发布后，替换下面这句话。 -->
文档站地址发布后更新在这里。

在那之前，`@sema-agent/cli` 包里自带的终端手册可以在线读（英文）：

- [第一次会话](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/first-session.md)
- [审批一次工具调用](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/approve-a-tool.md)
- [不开交互界面运行](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/run-without-the-screen.md)
- [连到你自己的引擎](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/connect-to-your-engine.md)
- [命令行参考](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/cli-reference.md)
- [设置参考](https://cdn.jsdelivr.net/npm/@sema-agent/cli/manual/settings-reference.md)

同样的页面也在已装包的 `manual/` 目录里。接下来可以看 [ROADMAP.md](./ROADMAP.md)，那里写着已经有的、正在做的和要做到的。

---

*Claude Code 是 Anthropic 的产品。Sema 是独立项目，与 Anthropic 没有隶属关系，也未获其背书。*
