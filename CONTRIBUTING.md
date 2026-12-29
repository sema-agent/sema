# Contributing

[中文](#参与方式)

This repository is the front door of the Sema Agent project. It holds the install scripts, the roadmap and the issue tracker. Each product is developed in its own repository, listed under [Related repositories](./README.md#related-repositories). Pull requests here cover the install scripts and documents; send a change to a product's code to that product's repository. By taking part you agree to the [code of conduct](./CODE_OF_CONDUCT.md).

## Report a bug

1. Run `sema known-limits` and search it for what you saw. If it is on record, the entry gives a workaround.
2. If it is not there, email <hello@sema-agent.com>. The issue tracker here is not open yet.
3. Include the output of `sema --version` and `sema doctor`, your operating system, how you installed Sema and the steps that lead to the problem.

Before you paste anything, remove API keys, tokens, internal addresses and anything else you would not post in public. `sema doctor` prints local paths; shorten them if they reveal more than you want.

## Ask for a feature

Use the **Feature request** template. Describe the situation you are in and what you are trying to get done. A concrete case is worth more than a proposed design.

## Ask a question or share a trial

Use the **Question** template. Notes from a first try are welcome there too: what worked, what did not, which model you connected.

## Fix something in this repository

Small changes to the install scripts (`install.sh`, `install.ps1`) and to the documents here are welcome. Until the contributor license agreement below is published, email <hello@sema-agent.com> to describe the change instead of opening a pull request. English is the main version of each document; if you cannot update the Chinese one, say so in the pull request. Two things help a lot:

- **Windows.** `install.ps1` has been run on Windows 11 (x64, Windows PowerShell 5.1), with and without Git for Windows. PowerShell 7 and Windows on ARM have not been tried yet: run it there with `-DryRun`, then for real, and report what happened.
- **Linux distributions** other than the common glibc ones.

Keep `install.sh` POSIX `sh` (it must pass `sh -n` and run under `dash`), and keep `install.ps1` ASCII-only, because Windows PowerShell 5.1 can misread other characters in a script without a byte order mark.

Before you contribute code, you need to sign a contributor license agreement (CLA) with Sema Agent Limited. The text and the way to sign it are coming soon. Bug reports, questions and suggestions don't need one.

## Build on Sema Agent

You do not need to change the product source for any of these. The [extension guide](https://sema-agent.com/extend/overview/) helps you pick a method. Publish under your own name and email <hello@sema-agent.com> to tell us about it.

- **Connectors.** [A connector](https://sema-agent.com/connectors/build-a-connector/) is an MCP server. The existing ones are Apache-2.0, and the contract is the `@sema-agent/connectors-contract` package on npm.
- **Skills.** A folder in `.sema/skills` that teaches the agent one procedure.
- **Plugins.** The `.claude-plugin/plugin.json` layout, installed from a marketplace, a Git repository or a folder. `sema plugin --help` lists the commands.
- **Mods.** Extension packages that subscribe to engine events. See [Mods](https://sema-agent.com/concepts/mods/) in the docs. A mod runs code with the agent's reach, so say clearly what yours does.

## Licenses

- Most Sema Agent packages are **BUSL-1.1**, a source-available license. It is not an open-source license. Personal use, study and research, doing your company's work with it, writing code for clients, installing it for a client for a fee (without renaming or rebranding it) and sharing it with other companies in your group are all free. Only two things need a commercial license from Sema Agent Limited: building Sema Agent itself into a product you ship to customers, and running it as a hosted service for others. Every version already released under BUSL-1.1 becomes Apache-2.0 no later than 2030-07-13. Future versions carry their own date.
- The connectors are **Apache-2.0**. `@sema-agent/client-core` and `@sema-agent/agent-types` are **MIT**.
- The license field in each package's package.json tells you which of these licenses it is under. BUSL-1.1 packages also include the license text and its change date. That text is still stricter than the scope above. For what you can use them for, go by Sema Agent Limited's written permission on the [license page](https://sema-agent.com/license/#scope). It covers every version already published.
- What you build on top (a connector, a skill, a plugin, a mod) is yours, under the license you choose.

## Security

Do not report vulnerabilities in a public issue. See [SECURITY.md](./SECURITY.md).

## Language

English and Chinese are both fine in issues and pull requests.

---

# 参与方式

本仓是 Sema Agent 项目的前门，放着安装脚本、路线图和 issue。每个产品在自己的仓库里开发，清单见[相关仓库](./README.zh-CN.md#相关仓库)。这里的 pull request 只收安装脚本和文档的修改；要改某个产品的代码，请提到那个产品的仓库。参与即表示你同意[行为准则](./CODE_OF_CONDUCT.md)。

## 报 bug

1. 先跑 `sema known-limits`，在里面搜一下你看到的现象。已经登记的条目会给出绕行办法。
2. 没有登记的，发邮件到 <hello@sema-agent.com>。这里的 issue 还没有开放。
3. 带上 `sema --version` 和 `sema doctor` 的输出、操作系统、安装方式，以及复现步骤。

粘贴之前，请去掉 API key、令牌、内网地址和任何你不愿公开的内容。`sema doctor` 会打印本机路径，觉得暴露太多可以截短。

## 提需求

用 **Feature request** 模板。写清你所处的情形和想办成的事。一个具体的例子比一份设计方案更有用。

## 提问，或者说说试用感受

用 **Question** 模板。第一次试用的记录也放这里，写哪里好用、哪里不行、接的是哪个模型。

## 修本仓里的东西

欢迎改进安装脚本（`install.sh`、`install.ps1`）和这里的文档。下面说的贡献者许可协议公布之前，请先发邮件到 <hello@sema-agent.com> 说明想怎么改，暂时不要提 pull request。文档以英文版为准，只改了其中一种语言时，请在 pull request 里说明。有两件事特别需要帮手。

- **Windows。** `install.ps1` 在 Windows 11（x64，Windows PowerShell 5.1）上跑过，装了 Git for Windows 和没装的各一遍。PowerShell 7 和 ARM 的 Windows 还没试过：请在这两种机器上先加 `-DryRun` 跑，再真装，然后把结果告诉我们。
- **Linux 发行版**，常见的 glibc 系之外的那些。

`install.sh` 要保持 POSIX `sh` 写法，过得了 `sh -n`，在 `dash` 下能跑。`install.ps1` 只用 ASCII 字符，因为 Windows PowerShell 5.1 读没有字节序标记的脚本时可能认错别的字符。

提交代码贡献前需要签署贡献者许可协议（CLA），签署对象是 Sema Agent Limited；协议文本与签署办法即将提供。反馈问题、提问和提建议不需要签。

## 在 Sema Agent 上面做东西

下面这些都不需要改产品源码。选哪种方式，看[扩展总览](https://sema-agent.com/zh/extend/overview/)。用你自己的名义发布，再发邮件到 <hello@sema-agent.com> 告诉我们。

- **连接器。** [连接器](https://sema-agent.com/zh/connectors/build-a-connector/)就是一个 MCP 服务器。现有的几个是 Apache-2.0，契约在 npm 上的 `@sema-agent/connectors-contract` 包里。
- **技能。** `.sema/skills` 下的一个目录，教代理一种做法。
- **插件。** 用 `.claude-plugin/plugin.json` 那种目录结构，从市场、Git 仓库或本地目录安装。命令见 `sema plugin --help`。
- **扩展包（mod）。** 订阅引擎事件的扩展。写法见文档的[扩展包](https://sema-agent.com/zh/concepts/mods/)一页。扩展包执行代码时够得着代理够得着的一切，请把它做什么写清楚。

## 许可

- Sema Agent 的多数包是 **BUSL-1.1**，源码公开，不属于开源许可。个人用、学习、研究，在公司里用它干活、接外包、给客户上门安装收服务费（不改名、不贴牌）、同一个集团里的公司共用，都免费。只有两种要向 Sema Agent Limited 取得商用授权：把 Sema Agent 本身做进你的产品，交给客户；拿它对外开托管服务。已经按 BUSL-1.1 发布的每个版本，最晚 2030-07-13 转为 Apache-2.0。以后的新版写它自己的日期。
- 连接器是 **Apache-2.0**，`@sema-agent/client-core` 和 `@sema-agent/agent-types` 是 **MIT**。
- 每个包用的是上面哪一种许可，看它 package.json 里的 license 一栏。BUSL-1.1 的包还带着许可证正文和转换日期。正文目前比上面的范围写得严，能怎么用，以[许可页](https://sema-agent.com/zh/license/#scope)上 Sema Agent Limited 的书面许可为准，它对所有已经发布的版本都有效。
- 你在上面做的东西（连接器、技能、插件、扩展包）归你，许可由你选。

## 安全

不要在公开的 issue 里报告漏洞，办法见 [SECURITY.md](./SECURITY.md)。

## 语言

issue 和 pull request 用中文或英文都可以。
