---
name: hue
description: "Control Philips Hue lights from Claude Code, at home and away from home. Use for /hue, 필립스 휴, 휴 조명, 조명 켜줘, 불 꺼줘, 밝기, 색 바꿔줘, 장면, 조명 상태, Hue bridge."
argument-hint: "[what the lights must do | status]"
---

# hue: Philips Hue control, at home and away

`hue` sends `openhue` commands to the Hue Bridge. It selects the route. Report to the user in the language of the user.

CLI: `~/.claude/skills/hue/bin/hue`

## Routes

| Route | Condition | Path |
|---|---|---|
| local | The bridge answers on the LAN of this Mac. | `openhue` runs on this Mac. |
| relay | The bridge does not answer here. | SSH to the relay host (for example through Tailscale). `openhue` runs there. |
| none | The two routes failed. | Exit 3. Report it. Do not try again in a loop. |

The relay host is a computer on the bridge LAN that stays on and has `openhue`. Set its SSH host name in `HUE_RELAY`, or write it on the first line of `~/.config/hue-skill/relay`. Without a relay host, only the local route works.

## Methods

Select the method from the client. The route selection above applies to each method.

| Method | Use it when | How |
|---|---|---|
| CLI | The agent can run a shell command (Claude Code, a script, a hook). | `hue <openhue arguments>` |
| MCP | The client cannot run a shell command (Claude Desktop, Cursor). | Add the output of `hue mcp-config` to the MCP settings of the client. The client then starts `hue mcp`. |
| Hue cloud Remote API | No computer stays on at home. | Not included. See Limits. |

In Claude Code, use the CLI method. Do not add the MCP server there, because it gives the same control twice.
Set `HUE_ROUTE=local` or `HUE_ROUTE=relay` to force a route.

## Procedure

1. Run `hue status` one time in a session. It is read-only.
2. If the route is not paired, stop. Tell the user to do the pairing below.
3. Read the names before the first change: `hue get room`, `hue get light`, `hue get scene`.
4. Change the lights with the names that step 3 printed. Do not guess a name.
5. After a change, read the state again and report the result.

## Commands

`hue` passes each argument to `openhue`. Brightness is 0 to 100. Temperature is 153 to 500 mirek. Run `hue set light --help` for the full flags.

- `hue set room "<room>" --on --brightness 40`
- `hue set room "<room>" --off`
- `hue set light "<light>" --on --rgb "#3399FF"`
- `hue set light "<light>" --on --temperature 300`
- `hue set scene "<scene>" --room "<room>"`

## Pairing (one time, the user does it)

Pairing needs a person at the bridge. An agent cannot press the button.

1. Relay route: `ssh -t <relay host> openhue setup`. Use the full path of `openhue` if the remote shell does not find it. Press the bridge button when the command asks.
2. Local route: on the home network, run `openhue setup` on this Mac and press the button.

Each Mac keeps its key in `~/.openhue/config.yaml`. Do not print, copy, or commit that file.

## Limits

- Do not open a bridge port to the internet. Remote access goes through Tailscale only.
- Lights change a real room. For "all lights" or a change at night, state the target before you run it.
- The Hue cloud Remote API is not part of this skill.

## Gate

`bash ~/.claude/skills/hue/gates/verify_hue.sh` must exit 0 before you report a change to this skill as complete.
