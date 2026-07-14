<div align="center">

<img src="assets/logo.svg" alt="Sema" height="72">

**属于你自己的 Claude Code 级智能体 —— 在终端、在网页、在你自己的云上。**

[![npm](https://img.shields.io/npm/v/%40sema-agent%2Fcli)](https://www.npmjs.com/package/@sema-agent/cli)
[![license: BUSL-1.1](https://img.shields.io/badge/license-BUSL--1.1-blue)](#许可协议)
[![core tests](https://img.shields.io/badge/core_tests-5%2C216_passing-brightgreen)](#为什么选-sema)
[![terminal-bench 2.0](https://img.shields.io/badge/terminal--bench_2.0-60%2F89_(k%3D1)-orange)](./BENCHMARKS.md)

<!-- HERO GIF: assets/hero.gif -->

[快速上手](#快速上手) · [为什么选 Sema](#为什么选-sema) · [Benchmark](#benchmark) · [横向对比](#横向对比) · [生态导航](#生态导航) · [许可协议](#许可协议)

[English](./README.md)

</div>

---

## Sema 是什么

Sema 是一个跑在你终端里的编码智能体:Claude Code 级的工具面、交互式 REPL、权限模式、子智能体,模型随你选。它背后的引擎是一个库 —— [`@sema-agent/core`](https://github.com/sema-agent/sema-core),同一套 agent 循环、记忆与持久化检查点,可以直接嵌进你自己的产品。整个技术栈都能自托管:一条命令,把网页端、服务端、隔离执行部署到你自己的机器或集群上,CLI 和网页共享同一个会话。

## 一图看全貌

<img src="assets/overview.svg" alt="Sema 全貌:CLI、Web 界面、CI/SDK 三个前端连接同一个大脑(Server + Engine:记忆、持久化检查点、多智能体、observer、策略/人工审批),由它驱动隔离执行 —— 本地 shell、沙箱执行单元或远程 runner。可部署在你的笔记本、Docker 单机或你的 k8s 集群。" width="100%">

<details>
<summary>文字版</summary>

```
  前端层                  大脑                     执行层
  ──────                  ────                     ──────
  CLI (sema)  ──┐   ┌─  Server + Engine  ─┐   ┌─  本地 shell
  Web 界面    ──┼──▶│   记忆              │──▶├─  沙箱执行单元
  CI / SDK    ──┘   │   持久化检查点      │   └─  远程 runner
                    │   多智能体          │
                    │   observer 监督     │
                    └─  策略 / 人工审批  ─┘

  部署形态:你的笔记本 ── 单机(Docker)── 你的 k8s 集群
```

</details>

## 快速上手

### 在终端里

```sh
npm install -g @sema-agent/cli

# 指向任何一个你自己掌控(或付费使用)的 OpenAI 兼容端点。
# 也可以直接运行 `sema`,首次启动的引导向导会带你完成配置。
export OPENAI_BASE_URL=https://your-llm-endpoint/v1
export OPENAI_API_KEY=your-key

sema "修复这个仓库里挂掉的测试"
```

就这些。不用注册账号,没有默认云端 —— 智能体在本地运行,只跟你自己配置的模型端点通信。

#### 一行命令安装

如果你喜欢一行命令,安装脚本做的事和上面的 npm 安装完全一样,只是多了检查(Node.js ≥ 18 检测、装后验证),别无其他:

```sh
curl -fsSL https://raw.githubusercontent.com/sema-agent/sema/main/install.sh | sh
```

Windows(PowerShell):

```powershell
irm https://raw.githubusercontent.com/sema-agent/sema/main/install.ps1 | iex
```

#### 从旧版本升级

如果 `npm install -g` 报 `EEXIST: file already exists ... bin/sema`,说明旧包(例如已废弃的 `@sema-ai/cli`)还占着 `sema` 命令。先卸载再安装,不要用 `--force`:

```sh
npm rm -g @sema-ai/cli   # 或 `npm ls -g` 显示的其他旧包
npm install -g @sema-agent/cli
```

#### Windows 用户注意

- **环境要求**:Node.js ≥ 18(`winget install OpenJS.NodeJS.LTS` 或 [nodejs.org](https://nodejs.org/en/download) 官方安装器)+ PowerShell 5+。
- **执行策略**:PowerShell 里 `sema` 会解析到 `sema.ps1` shim,Windows 10/11 客户端默认的 `Restricted` 策略会报 "running scripts is disabled"。三选一即可解决:改用 `cmd.exe`(走 `sema.cmd`)、在 PowerShell 里显式调用 `sema.cmd`、或执行 `Set-ExecutionPolicy -Scope CurrentUser RemoteSigned`。(`irm ... | iex` 管道安装不受影响 —— 它在内存中执行。)
- **PATH**:用标准 Node.js 安装器则无需任何操作(`%APPDATA%\npm` 已在 `PATH` 里)。便携版 Node、nvm-windows 或自定义 prefix 用户:把 `npm config get prefix` 输出的目录加进 `PATH` —— 注意 Windows 上命令 shim 就落在 prefix 根目录本身,不在 `prefix\bin` 下。
- **环境变量**用 PowerShell 语法(上文的 `export` 写法只适用于 POSIX shell):

  ```powershell
  $env:OPENAI_BASE_URL = "https://your-llm-endpoint/v1"
  $env:OPENAI_API_KEY  = "your-key"
  ```

  (`cmd.exe` 里用:`set OPENAI_API_KEY=your-key`。)
- **企业代理 / 镜像源**:镜像源同步新版本可能滞后。装不到最新版时,加上 `--registry=https://registry.npmjs.org`。

### 在你自己的云上

想让同一个智能体跑在一个 URL 后面 —— 网页界面、持久会话、手机上点审批、隔离执行?一条命令把整栈部署到你自己的机器或集群(Docker 单机或 Kubernetes):**[sema-agent/sema-deploy](https://github.com/sema-agent/sema-deploy)**。

<img src="assets/architecture.svg" alt="Sema 部署架构:CLI 与 Web 界面通过自托管的 sema server(引擎内核 + 持久会话存储)共享会话,由 server 把工作分发到隔离执行通道 —— 本地 shell、沙箱执行单元或远程 runner;registry/config center 是可选的、同样自托管的组件。全部自托管,没有默认云端。" width="100%">

部署完,把 CLI 指向**你自己的**部署地址 —— 没有默认端点,地址永远由你显式传入:

```sh
sema cloud login --registry https://sema.your-domain.example
```

## 为什么选 Sema

### Claude Code 级体验

CLI 对着真实的 Claude Code 体验逐项打造并持续校验:流式 REPL、斜杠命令面板、`@file` 文件提及、`/permissions` / `/model` / `/effort` 交互面板、`Shift+Tab` 循环切换权限模式、`Ctrl-B` 后台运行、暂存提示词、一键唤起 `$EDITOR` —— 全部由真 PTY 终端测试覆盖,不止是组件快照。terminal-bench 2.0 上,引擎在我们的自托管评测中拿到 **60/89**(具体条件与方差见 [Benchmark](#benchmark) —— 我们公开完整方法论)。

### 完全属于你

模型自带、基础设施自带。Sema 支持任何 OpenAI 兼容端点和 Anthropic API —— 不绑定任何 API key,不强制注册。也没有任何 phone-home:除非你主动配置,否则没有一个字节离开你的机器。

### 生产级成熟度

这不是一个周末攒出来的聊天接口套壳。全栈的数字:

| | |
|---:|---|
| **5,216** | 核心引擎公开树测试全绿 |
| **80+** | 覆盖 CLI 的真 PTY 终端测试套件 |
| **38+** | 引擎设计文档引用的研究论文 |
| **340+** | 全栈累计发布版本数 |

引擎内部:持久化检查点(任务可以在一个副本上挂起、在另一个副本上恢复)、带防篡改决策绑定的人工审批(HITL)、长期记忆、多智能体 workflow,以及监督运行中智能体的 observer 层。

### 想上云,随时上

终端里跑的引擎,和服务端跑的是同一个。会话在 CLI 里开始,到网页上接着聊 —— 是同一个会话,不是同步的把戏。执行拆分为隔离单元:文件和 shell 操作发生在沙箱里,而不是你的服务器上。任务不怕断线:合上笔记本,任务继续跑,重连后进度追上来。

## Benchmark

受控对照 —— 同机、同模型、同 harness,自托管:

| Agent | 最好成绩 | 条件 |
|---|---|---|
| **Sema(引擎 v1.261)** | **60/89(67.4%)** | terminal-bench 2.0 全量 89 题,deepseek-v4-pro,k=1 单次运行,自托管 Harbor harness |
| Claude Code v2.1.201(同模型同 harness,我们自跑) | 54/89(60.7%) | 三轮取最佳,机器/模型/数据集完全一致 |
| Sema 近期版本稳定区间 | 54–60/89 | k=1 单腿自然方差 ±3–4 |

诚实的小字:以上是**自报的单次运行(k=1)**数字 —— 60 是峰值样本,54–60 是近期区间。Claude Code 那一行是**我们自己**在完全一致的机器+模型+harness 上跑 CC v2.1.201 得到的(同条件公平对照,但不是 Anthropic 官方数字)。terminal-bench 官方榜单每题取 **≥5 次运行的均值** —— 口径不同,请勿把我们的单次成绩与官方榜直接对比。官方榜参考分数、完整方法论,以及复现(或推翻)我们所需的一切:**[BENCHMARKS.md](./BENCHMARKS.md)**。

## 横向对比

| | Sema | Claude Code |
|---|---|---|
| 源码 | 引擎与部署栈源码公开(BUSL-1.1,source-available);CLI 以 npm 包分发 | 闭源 |
| 模型 | 任何 OpenAI 兼容端点,或 Anthropic API | Anthropic 系模型 |
| 云 | 自托管,一条命令,CLI 与网页共享会话 | 托管云(claude.ai) |
| 引擎作为库 | 是 —— `@sema-agent/core` | Agent SDK |

第三方各格以其公开文档为准。完整功能矩阵(含 opencode、Kimi CLI,每格附出处链接)见 **[COMPARISON.md](./COMPARISON.md)**。

## 生态导航

| 仓库 | 是什么 | 状态 |
|---|---|---|
| [sema-agent/sema](https://github.com/sema-agent/sema) | 本仓 —— `sema` CLI 的家:发布、文档、issue;生态入口 | 已公开 |
| [sema-agent/sema-core](https://github.com/sema-agent/sema-core) | 智能体引擎,以 [`@sema-agent/core`](https://www.npmjs.com/package/@sema-agent/core) 发布 | 已公开 |
| [sema-agent/sema-deploy](https://github.com/sema-agent/sema-deploy) | 一条命令自托管部署(Docker 单机或 k8s) | 已公开 |
| sema-service | 服务端与编排层 | 即将公开 |
| sema-web | 网页前端 | 即将公开 |

## 参与开发

`sema` CLI 以 npm 包 [`@sema-agent/cli`](https://www.npmjs.com/package/@sema-agent/cli) 分发(BUSL-1.1),其源码树目前不在本仓公开 —— 本仓是 CLI 的发布、文档与 [issue](https://github.com/sema-agent/sema/issues) 主页。CLI 由真 PTY 终端测试持续校验:没有真实终端覆盖的 UI 改动不算完成。

引擎在 [sema-core](https://github.com/sema-agent/sema-core) 开放开发,部署工具链在 [sema-deploy](https://github.com/sema-agent/sema-deploy)。

## 许可协议

[BUSL-1.1](./LICENSE):

- 个人、教育、研究及其他非商业用途 **免费**。
- **商业生产使用需要商业授权** —— 详见 [LICENSE](./LICENSE),或开 issue 联系我们。
- **2030-07-13 起自动转为 Apache-2.0。**

## Star History

[![Star History Chart](https://api.star-history.com/svg?repos=sema-agent/sema&type=Date)](https://star-history.com/#sema-agent/sema&Date)

---

*Claude Code 是 Anthropic 的产品。Sema 是独立项目,与 Anthropic 无关联、未获其背书;提及该名称仅用于指明对比对象。*
