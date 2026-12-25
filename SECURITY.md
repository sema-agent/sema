# Security policy

[中文](#安全策略)

## Report a vulnerability

**A private reporting channel has not been published yet.** Until it is listed here, please do not describe vulnerability details in a public issue, pull request or discussion.

<!-- TODO(maintainers): turn on "Private vulnerability reporting" in this repository's settings and update its line below, or remove the line. -->
<!-- TODO(maintainers): replace the email placeholder below with the real security contact address. -->

- **GitHub private reporting:** to be announced.
- **Email:** to be announced.

When the channel opens, include:

- the package and version (`sema --version`, or `npm view @sema-agent/<name> version`),
- your operating system and how you installed,
- what an attacker can do, and the steps to reproduce it,
- whether the problem is already known to anyone else.

Remove API keys, tokens and private addresses from logs before you send them.

## What is in scope

- The packages published on npm under `@sema-agent`.
- The install scripts in this repository, `install.sh` and `install.ps1`, also served from `https://sema-agent.com`.

Fixes go into the newest published version of each package. Releases are frequent, so check that the problem still exists on the latest version before you report it.

## What to expect

Once the channel is open, a maintainer confirms that the report arrived, asks questions if something is unclear and tells you when a fix is published. Please give us the chance to ship the fix before you publish details.

<!-- TODO(maintainers): add response-time targets here once they are decided. -->

## Not a vulnerability

Behaviour that is already listed in `sema known-limits` is a known limit. If you believe one of those entries has security consequences that the entry does not mention, treat it as a vulnerability and follow the steps above.

---

# 安全策略

## 报告漏洞

**私下报告的渠道还没有公布。** 在这里列出渠道之前，请不要在公开的 issue、pull request 或讨论里描述漏洞细节。

<!-- TODO(maintainers): turn on "Private vulnerability reporting" in this repository's settings and update its line below, or remove the line. -->
<!-- TODO(maintainers): replace the email placeholder below with the real security contact address. -->

- **GitHub 私下报告：** 待公布。
- **邮件：** 待公布。

渠道开放后，报告里请写明：

- 哪个包、哪个版本（`sema --version`，或 `npm view @sema-agent/<包名> version`），
- 操作系统和安装方式，
- 攻击者能做到什么，以及复现步骤，
- 这个问题是否已经有别人知道。

发日志之前，请去掉 API key、令牌和内网地址。

## 范围

- npm 上 `@sema-agent` 名下已发布的包。
- 本仓里的安装脚本 `install.sh` 和 `install.ps1`，官网 `https://sema-agent.com` 上提供的是同一份。

修复进各包最新发布的版本。发版很频繁，报告之前请先确认问题在最新版上还在。

## 之后会怎样

渠道开放后，维护者会确认收到报告，有不清楚的地方会问你，修复发布时会告诉你。请在修复发布之前先不要公开细节。

<!-- TODO(maintainers): add response-time targets here once they are decided. -->

## 不算漏洞的

`sema known-limits` 里已经登记的行为属于已知限制。如果你认为其中某一条有条目里没写到的安全后果，请当作漏洞处理，按上面的办法来。
