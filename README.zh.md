# hue-skill

用自然语言控制 Philips Hue 灯光的 Claude Code 技能。它会自行选择通往 Hue Bridge 的路径：在家时直接连接 Bridge，外出时经由家中的一台电脑。

[English](README.md) | [한국어](README.ko.md) | [日本語](README.ja.md) | **简体中文**

![hue-skill: 说明示意图，并非实际应用截图](assets/zh/hero.png)

0.3.0 · MIT

## 为什么使用

| | |
| --- | --- |
| 在家和外出用同一条命令 | `hue` 先检查 Bridge 在当前网络中是否有响应。有响应时，在本机运行 `openhue`。没有响应时，通过 SSH 在中继主机上运行同一条命令。两种情况下输入的命令相同。 |
| 不向互联网开放端口 | 远程访问通过 SSH 连接你已有的电脑，例如经由 Tailscale。本技能不转发 Bridge 端口，也不使用 Hue 云端 API。Bridge 密钥只保存在每台电脑的 `openhue` 配置文件中。 |
| 代理遵循的固定流程 | SKILL.md 要求 Claude 先读取房间、灯和场景的名称，只使用读到的名称，并在更改后再次读取状态。这样可以避免猜测房间名，并让你得到实际结果的报告。 |

## 快速开始

需要 Philips Hue Bridge、带有 bash、curl 和 ssh 的 macOS（尚未在 Linux 上测试），以及 openhue CLI。以下命令在终端中输入。`openhue setup` 要在家中网络上运行，出现提示时按下 Bridge 按钮。若要在外使用，还需要一台与 Bridge 处于同一网络、始终开机的电脑。那台电脑也要完成 `openhue` 配对并能用 SSH 密钥登录，然后把它的 SSH 主机名写入 `HUE_RELAY`。openhue 的安装命令来自 openhue 项目，如有变化请查看该项目的 README。

```text
brew install openhue/cli/openhue-cli
git clone https://github.com/grow1023/hue-skill ~/.claude/skills/hue
openhue setup
bash ~/.claude/skills/hue/gates/verify_hue.sh
~/.claude/skills/hue/bin/hue status
```

检查脚本会输出 `PASS verify_hue` 以及找到的路径。`hue status` 输出路径（`local`、`relay` 或 `none`）以及配置文件和中继主机的状态。之后可以让 Claude Code 更改灯光，或运行 `hue get room`。

## 工作原理

每次调用 `hue` 时，它只做一次路径选择，然后把参数原样传给 `openhue`。只有当 Bridge 在当前网络中没有响应、并且设置了中继主机时，才会走中继路径。设置 `HUE_ROUTE=local` 或 `HUE_ROUTE=relay` 可跳过检查。

![工作原理: 说明示意图，并非实际应用截图](assets/zh/architecture.png)

### 检查 Bridge

`hue` 从本机的 `openhue` 配置中读取 Bridge 地址，并在 1 秒时限内向 Bridge 请求其公开配置。

### 选择路径

Bridge 有响应时，路径为 `local`。Bridge 无响应而中继主机通过 SSH 有响应时，路径为 `relay`。两者都不可用时，`hue` 以退出码 3 停止，不再重试。

### 运行 openhue

在直接路径上，`openhue` 在本机运行。在中继路径上，`hue` 会逐个转义参数，并在中继主机上运行 `openhue`。`hue mcp` 走同一条路径，启动 `openhue` 的 MCP 服务器。

## 使用场景

### 用自然语言提出请求

在 Claude Code 中说“把客厅调到 40%”。技能会读取房间名称，然后运行 `hue set room "<room>" --on --brightness 40`。

### 在外面关灯

处于其他网络时，同样的请求会经由中继主机。离开家时不需要更改任何设置。

### 在任何客户端中使用

Claude Code、shell 脚本或钩子把 `hue` 当作命令调用。`bin/hue-signal` 会在 Claude Code 等待批准时把指定的灯短暂变成橙色，完成时变成绿色，然后恢复原状。Claude Desktop 和 Cursor 不能运行 shell 命令，因此把 `hue mcp-config` 的输出加入它们的 MCP 设置。

![在家和外出用同一条命令: 说明示意图，并非实际应用截图](assets/zh/gallery-1.png)

![不向互联网开放端口: 说明示意图，并非实际应用截图](assets/zh/gallery-2.png)

![代理遵循的固定流程: 说明示意图，并非实际应用截图](assets/zh/gallery-3.png)

## 限制与隐私

- 必须有 Hue Bridge。仅支持蓝牙的灯泡无法使用。每台运行 `openhue` 的电脑都需要有人按一次 Bridge 按钮。

- 在外使用时，需要一台位于 Bridge 网络中、始终开机的自有电脑，以及通往它的私有连接（如 Tailscale 或 VPN）。本技能不负责建立该连接。中继路径会在远程 PATH 中加入 `/opt/homebrew/bin` 和 `/usr/local/bin`，并要求 `openhue` 位于这些目录或默认 PATH 中。

- 只支持一个 Bridge 和一台中继主机。本地检查读取 `openhue` 配置文件中出现的第一个 IPv4 地址。

- Bridge 密钥可以控制你的灯光。它保存在每台电脑的 `~/.openhue/config.yaml` 中。不要把它复制到本文件夹；如果检查脚本在这里发现类似密钥的字符串，检查会失败。本技能不向任何云服务发送数据。灯光会改变真实的房间，因此 SKILL.md 要求代理在更改全部灯光之前先说明目标。

- 不包含 Hue 云端 Remote API。如果家中没有始终开机的电脑，就无法在外连接 Bridge。

## 验证状态

- **已验证运行**: 已运行检查脚本 `gates/verify_hue.sh`，退出码为 0。它检查脚本语法、自测、路径输出、SKILL.md 的头部信息，以及文件夹中没有类似密钥的字符串。
- **已验证运行**: 在没有 Bridge 的网络中，`hue` 选择了中继路径，`openhue version` 经由中继主机返回了结果。包含空格、分号和 shell 命令的参数作为单个参数传给了远程 `openhue`，没有被执行。
- **已验证运行**: 通过中继路径运行 `hue set room`，把一个房间的亮度从 29% 调到 60% 再调回。`hue get light` 显示了这两个值，另一个房间的灯没有变化。
- **已验证运行**: `hue mcp` 在中继路径上响应了 MCP 的 `initialize` 和 `tools/list` 请求。自检会确认路径探测不会从标准输入读走 MCP 请求。
- **已验证运行**: `hue-signal done` 把两盏灯设为绿色、亮度 80%，约 6 秒后恢复了保存的颜色和亮度。新的 Claude Code 进程运行了 Stop 钩子，在安静时段脚本只写入一行日志。
- **文档说明**: 尚未测试：在 Bridge 网络中的直接路径、在 Claude Desktop 或 Cursor 中注册 MCP、场景命令，以及真实批准提示触发的橙色等待信号。

## 下一步

代理遵循的流程见 `SKILL.md`，路径选择逻辑见 `bin/hue`（约 45 行）。灯光命令本身属于 openhue-cli（https://github.com/openhue/openhue-cli）。 openhue-cli 也自带用于控制灯光的代理技能。如果只在家中网络内使用，那个技能已经足够。本仓库增加的是在本地路径和中继路径之间进行选择的部分。

<details>
<summary>依据列表</summary>

[JSON](docs/showcase/sources.json)

- `ev-routes`: `SKILL.md`, L13–L21 (文档说明)
- `ev-procedure`: `SKILL.md`, L36–L42 (文档说明)
- `ev-commands`: `SKILL.md`, L44–L52 (文档说明)
- `ev-pairing`: `SKILL.md`, L54–L61 (文档说明)
- `ev-limits`: `SKILL.md`, L63–L67 (文档说明)
- `ev-route-code`: `bin/hue`, L12–L17 (已验证运行)
- `ev-quote`: `bin/hue`, L18–L18 (已验证运行)
- `ev-relay-cfg`: `bin/hue`, L7–L10 (已检查代码)
- `ev-dispatch`: `bin/hue`, L41–L45 (已验证运行)
- `ev-selftest`: `bin/hue`, L31–L38 (已验证运行)
- `ev-gate`: `gates/verify_hue.sh`, L1–L17 (已验证运行)
- `ev-license`: `LICENSE`, L1–L3 (文档说明)
- `ev-methods`: `SKILL.md`, L23–L34 (文档说明)
- `ev-mcp`: `bin/hue`, L23–L24 (已验证运行)
- `ev-signal`: `bin/hue-signal`, L1–L45 (已验证运行)
- `ev-signal-doc`: `SKILL.md`, L69–L81 (文档说明)

- `one-command` → `ev-route-code`, `ev-dispatch`
- `no-open-port` → `ev-limits`, `ev-relay-cfg`
- `agent-procedure` → `ev-procedure`, `ev-commands`
- `probe` → `ev-route-code`
- `choose` → `ev-route-code`, `ev-relay-cfg`, `ev-dispatch`
- `run` → `ev-dispatch`, `ev-quote`, `ev-mcp`
- `uc-plain` → `ev-procedure`, `ev-commands`
- `uc-away` → `ev-routes`, `ev-dispatch`
- `uc-clients` → `ev-methods`, `ev-mcp`, `ev-dispatch`, `ev-signal-doc`
- `lim-bridge` → `ev-pairing`
- `lim-relay` → `ev-routes`, `ev-relay-cfg`
- `lim-one` → `ev-relay-cfg`
- `lim-privacy` → `ev-limits`, `ev-gate`
- `lim-cloud` → `ev-methods`, `ev-limits`
- `ver-gate` → `ev-gate`, `ev-selftest`
- `ver-relay` → `ev-route-code`, `ev-quote`
- `ver-light` → `ev-dispatch`, `ev-commands`
- `ver-mcp` → `ev-mcp`, `ev-selftest`
- `ver-signal` → `ev-signal`, `ev-signal-doc`
- `ver-not` → `ev-commands`, `ev-methods`
- `quickstart` → `ev-gate`, `ev-pairing`, `ev-routes`

</details>
