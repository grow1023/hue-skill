# hue-skill

A Claude Code skill that controls Philips Hue lights in plain language. It finds a route to your Hue Bridge by itself: directly on your home network, or through a computer at home when you are away.

**English** | [한국어](README.ko.md) | [日本語](README.ja.md) | [简体中文](README.zh.md)

![hue-skill: Explanatory diagram, not an application screenshot](assets/hero.png)

0.1.0 · MIT

## Why use it

| | |
| --- | --- |
| One command at home and away | `hue` checks whether the bridge answers on the current network. If it does, `openhue` runs on this computer. If it does not, `hue` runs the same command on your relay host over SSH. You type the same command in both cases. |
| No port opened to the internet | Remote access uses SSH to a computer you already own, for example over Tailscale. The skill does not forward a bridge port and does not use the Hue cloud API. The bridge key stays in the `openhue` config file on each computer. |
| A fixed procedure for the agent | SKILL.md tells Claude to read the room, light and scene names first, to use only those names, and to read the state again after a change. This prevents a guessed room name and gives you a report of the actual result. |

## Quick start

A Philips Hue Bridge, macOS with bash, curl and ssh (Linux is not tested), and the openhue CLI. Enter these commands in a terminal. Run `openhue setup` on your home network and press the bridge button when it asks. For use away from home you also need a computer on the bridge network that stays on, has `openhue` paired, and accepts your SSH key. Put its SSH host name in `HUE_RELAY`. The install command for openhue comes from the openhue project; check its README if it changes.

```text
brew install openhue/cli/openhue-cli
git clone https://github.com/grow1023/hue-skill ~/.claude/skills/hue
openhue setup
bash ~/.claude/skills/hue/gates/verify_hue.sh
~/.claude/skills/hue/bin/hue status
```

The gate prints `PASS verify_hue` with the route it found. `hue status` prints the route (`local`, `relay` or `none`) and whether the config and the relay host are present. After that, ask Claude Code to change a light, or run `hue get room`.

## How it works

Each `hue` call makes one decision and then passes your arguments to `openhue` without change. The relay branch runs only when the bridge does not answer on the current network and a relay host is set.

![How it works: Explanatory diagram, not an application screenshot](assets/architecture.png)

### Check the bridge

`hue` reads the bridge address from the local `openhue` config and asks the bridge for its public config, with a 1 second limit.

### Select the route

If the bridge answers, the route is `local`. If not, and the relay host answers over SSH, the route is `relay`. If neither works, `hue` stops with exit code 3 and does not try again.

### Run openhue

On the local route `openhue` runs here. On the relay route `hue` quotes every argument and runs `openhue` on the relay host. The SSH connection stays open for 2 minutes for the next command.

## Use cases

### Ask in plain language

Say "set the living room to 40 percent" in Claude Code. The skill reads the room names and runs `hue set room "<room>" --on --brightness 40`.

### Turn lights off from outside

On another network, the same request goes through your relay host. You do not change a setting when you leave home.

### Use it in a script or a hook

`hue` is a plain command, so a shell script or a Claude Code hook can call it, for example to change a light when a long job ends.

![One command at home and away: Explanatory diagram, not an application screenshot](assets/gallery-1.png)

![No port opened to the internet: Explanatory diagram, not an application screenshot](assets/gallery-2.png)

![A fixed procedure for the agent: Explanatory diagram, not an application screenshot](assets/gallery-3.png)

## Limits and privacy

- You need a Hue Bridge. Bluetooth-only bulbs do not work. A person must press the bridge button one time for each computer that runs `openhue`.

- Away from home you need your own always-on computer on the bridge network and a private path to it, such as Tailscale or a VPN. This skill does not set that up. The relay route adds `/opt/homebrew/bin` and `/usr/local/bin` to the remote PATH and expects `openhue` there or on the default PATH.

- One bridge and one relay host. The local check reads the first IPv4 address in the `openhue` config file.

- The bridge key gives control of your lights. It stays in `~/.openhue/config.yaml` on each computer. Do not copy it into this folder; the gate fails if it finds a key-like string here. The skill sends nothing to a cloud service. Lights change a real room, so SKILL.md tells the agent to state the target before a change to all lights.

## Verification

- **Execution verified**: The gate `gates/verify_hue.sh` ran and exited 0. It checks the script syntax, the self-test, the route output, the SKILL.md frontmatter and that no key-like string is in the folder.
- **Execution verified**: On a network without the bridge, `hue` selected the relay route and `openhue version` answered through the relay host. An argument with a space, a semicolon and a shell command reached the remote `openhue` as one argument and did not run.
- **Documented**: Not tested yet: a change to a real light, and the local route on the bridge network. The command examples follow the openhue-cli source, and were not run against a bridge.

## Next steps

Read `SKILL.md` for the procedure the agent follows, and `bin/hue` for the route logic (about 40 lines). The light commands themselves belong to openhue-cli (https://github.com/openhue/openhue-cli). openhue-cli also ships its own agent skill for light control. If you only use the lights on your home network, that skill is enough. This repository adds the choice between the local route and the relay route.

<details>
<summary>Source map</summary>

[JSON](docs/showcase/sources.json)

- `ev-routes`: `SKILL.md`, L13–L21 (Documented)
- `ev-procedure`: `SKILL.md`, L23–L29 (Documented)
- `ev-commands`: `SKILL.md`, L31–L39 (Documented)
- `ev-pairing`: `SKILL.md`, L41–L48 (Documented)
- `ev-limits`: `SKILL.md`, L50–L54 (Documented)
- `ev-route-code`: `bin/hue`, L12–L15 (Execution verified)
- `ev-quote`: `bin/hue`, L16–L16 (Execution verified)
- `ev-relay-cfg`: `bin/hue`, L7–L10 (Source inspected)
- `ev-dispatch`: `bin/hue`, L35–L38 (Source inspected)
- `ev-selftest`: `bin/hue`, L27–L32 (Execution verified)
- `ev-gate`: `gates/verify_hue.sh`, L1–L16 (Execution verified)
- `ev-license`: `LICENSE`, L1–L3 (Documented)

- `one-command` → `ev-route-code`, `ev-dispatch`
- `no-open-port` → `ev-limits`, `ev-relay-cfg`
- `agent-procedure` → `ev-procedure`, `ev-commands`
- `probe` → `ev-route-code`
- `choose` → `ev-route-code`, `ev-relay-cfg`, `ev-dispatch`
- `run` → `ev-dispatch`, `ev-quote`
- `uc-plain` → `ev-procedure`, `ev-commands`
- `uc-away` → `ev-routes`, `ev-dispatch`
- `uc-script` → `ev-dispatch`
- `lim-bridge` → `ev-pairing`
- `lim-relay` → `ev-routes`, `ev-relay-cfg`
- `lim-one` → `ev-relay-cfg`
- `lim-privacy` → `ev-limits`, `ev-gate`
- `ver-gate` → `ev-gate`, `ev-selftest`
- `ver-relay` → `ev-route-code`, `ev-quote`
- `ver-not` → `ev-commands`, `ev-dispatch`
- `quickstart` → `ev-gate`, `ev-pairing`, `ev-routes`

</details>
