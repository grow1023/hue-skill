# hue-skill

말로 필립스 휴 조명을 제어하는 Claude Code 스킬입니다. Hue 브리지로 가는 길을 스스로 고릅니다. 집 안에서는 브리지에 직접 요청하고, 집 밖에서는 집에 있는 컴퓨터를 거칩니다.

[English](README.md) | **한국어** | [日本語](README.ja.md) | [简体中文](README.zh.md)

![hue-skill: 설명용 도식이며 실제 앱 화면이 아닙니다](assets/ko/hero.png)

0.3.0 · MIT

## 왜 쓰나요

| | |
| --- | --- |
| 집 안과 밖에서 같은 명령 | `hue`는 지금 네트워크에서 브리지가 응답하는지 먼저 확인합니다. 응답하면 이 컴퓨터에서 `openhue`를 실행합니다. 응답하지 않으면 같은 명령을 SSH로 중계 컴퓨터에서 실행합니다. 두 경우 모두 입력하는 명령은 같습니다. |
| 인터넷에 포트를 열지 않음 | 집 밖에서는 이미 가지고 있는 컴퓨터에 SSH로 접속합니다. Tailscale 같은 사설 연결을 쓰면 됩니다. 이 스킬은 브리지 포트를 외부에 열지 않고 Hue 클라우드 API도 쓰지 않습니다. 브리지 키는 각 컴퓨터의 `openhue` 설정 파일에만 남습니다. |
| 에이전트가 따르는 정해진 절차 | SKILL.md는 Claude에게 방, 조명, 장면 이름을 먼저 읽고, 읽은 이름만 쓰고, 바꾼 뒤에 상태를 다시 읽으라고 지시합니다. 그래서 방 이름을 짐작해서 쓰는 일을 막고, 실제 결과를 보고받을 수 있습니다. |

## 빠른 시작

Philips Hue 브리지, bash·curl·ssh가 있는 macOS(Linux에서는 시험하지 않았습니다), openhue CLI가 필요합니다. 아래 명령은 터미널에 입력합니다. `openhue setup`은 집 네트워크에서 실행하고, 안내가 나오면 브리지 버튼을 누릅니다. 집 밖에서 쓰려면 브리지와 같은 네트워크에 항상 켜져 있는 컴퓨터가 하나 더 필요합니다. 그 컴퓨터에도 `openhue`를 연결해 두고 SSH 키로 접속할 수 있어야 하며, SSH 호스트 이름을 `HUE_RELAY`에 넣습니다. openhue 설치 명령은 openhue 프로젝트의 것이므로, 바뀌었으면 그쪽 README를 확인해 주십시오.

```text
brew install openhue/cli/openhue-cli
git clone https://github.com/grow1023/hue-skill ~/.claude/skills/hue
openhue setup
bash ~/.claude/skills/hue/gates/verify_hue.sh
~/.claude/skills/hue/bin/hue status
```

검사 스크립트가 찾은 경로와 함께 `PASS verify_hue`를 출력합니다. `hue status`는 경로(`local`, `relay`, `none`)와 설정 파일, 중계 컴퓨터의 상태를 출력합니다. 그다음에는 Claude Code에 조명을 바꿔 달라고 말하거나 `hue get room`을 실행하면 됩니다.

## 어떻게 작동하나요

`hue`는 호출될 때마다 경로를 한 번 정하고, 받은 인자를 바꾸지 않고 `openhue`에 넘깁니다. 중계 경로는 지금 네트워크에서 브리지가 응답하지 않고 중계 호스트가 설정되어 있을 때만 씁니다. `HUE_ROUTE=local`이나 `HUE_ROUTE=relay`를 지정하면 확인을 건너뜁니다.

![어떻게 작동하나요: 설명용 도식이며 실제 앱 화면이 아닙니다](assets/ko/architecture.png)

### 브리지 확인

`hue`는 이 컴퓨터의 `openhue` 설정에서 브리지 주소를 읽고, 1초 제한으로 브리지에 공개 설정을 요청합니다.

### 경로 선택

브리지가 응답하면 경로는 `local`입니다. 응답하지 않는데 중계 컴퓨터가 SSH로 응답하면 `relay`입니다. 둘 다 안 되면 `hue`는 종료 코드 3으로 멈추고 다시 시도하지 않습니다.

### openhue 실행

직접 경로에서는 이 컴퓨터에서 `openhue`를 실행합니다. 중계 경로에서는 인자를 하나씩 인용해서 중계 호스트의 `openhue`를 실행합니다. `hue mcp`도 같은 경로로 `openhue`의 MCP 서버를 시작합니다.

## 사용 예시

### 말로 부탁하기

Claude Code에 "거실을 40퍼센트로 해 줘"라고 말합니다. 스킬이 방 이름을 읽은 뒤 `hue set room "<room>" --on --brightness 40`을 실행합니다.

### 밖에서 조명 끄기

다른 네트워크에 있을 때는 같은 요청이 중계 컴퓨터를 거쳐 갑니다. 집을 나설 때 설정을 바꿀 필요가 없습니다.

### 어느 클라이언트에서나 사용

Claude Code, 셸 스크립트, 훅은 `hue`를 명령으로 부릅니다. `bin/hue-signal`은 Claude Code가 승인을 기다리면 지정한 조명을 주황색으로, 작업을 마치면 초록색으로 잠깐 바꾼 뒤 원래대로 되돌립니다. Claude Desktop과 Cursor는 셸 명령을 실행하지 못하므로 `hue mcp-config`의 출력을 MCP 설정에 넣습니다.

![집 안과 밖에서 같은 명령: 설명용 도식이며 실제 앱 화면이 아닙니다](assets/ko/gallery-1.png)

![인터넷에 포트를 열지 않음: 설명용 도식이며 실제 앱 화면이 아닙니다](assets/ko/gallery-2.png)

![에이전트가 따르는 정해진 절차: 설명용 도식이며 실제 앱 화면이 아닙니다](assets/ko/gallery-3.png)

## 한계와 개인정보

- Hue 브리지가 있어야 합니다. 블루투스만 되는 전구는 쓸 수 없습니다. `openhue`를 실행하는 컴퓨터마다 사람이 브리지 버튼을 한 번 눌러야 합니다.

- 집 밖에서 쓰려면 브리지 네트워크에 항상 켜져 있는 본인 컴퓨터와, 거기까지 가는 사설 연결(Tailscale이나 VPN)이 있어야 합니다. 이 스킬은 그 연결을 만들어 주지 않습니다. 중계 경로는 원격 PATH에 `/opt/homebrew/bin`과 `/usr/local/bin`을 더하며, `openhue`가 그곳이나 기본 PATH에 있어야 합니다.

- 브리지 하나와 중계 컴퓨터 하나만 다룹니다. 직접 경로 확인은 `openhue` 설정 파일에서 처음 나오는 IPv4 주소를 읽습니다.

- 브리지 키가 있으면 조명을 제어할 수 있습니다. 키는 각 컴퓨터의 `~/.openhue/config.yaml`에 남습니다. 이 폴더로 복사하지 마십시오. 키처럼 보이는 문자열이 이 폴더에 있으면 검사가 실패합니다. 이 스킬은 클라우드 서비스로 아무것도 보내지 않습니다. 조명은 실제 방을 바꾸므로, SKILL.md는 모든 조명을 바꾸기 전에 대상을 먼저 말하라고 에이전트에게 지시합니다.

- Hue 클라우드 Remote API는 넣지 않았습니다. 집에 항상 켜져 있는 컴퓨터가 없으면 집 밖에서 브리지에 연결할 수 없습니다.

## 검증 상태

- **실행 확인**: 검사 스크립트 `gates/verify_hue.sh`를 실행했고 종료 코드 0으로 끝났습니다. 스크립트 문법, 자체 시험, 경로 출력, SKILL.md 머리말, 폴더에 키처럼 보이는 문자열이 없는지를 확인합니다.
- **실행 확인**: 브리지가 없는 네트워크에서 `hue`가 중계 경로를 골랐고, 중계 컴퓨터를 거쳐 `openhue version`이 응답했습니다. 공백, 세미콜론, 셸 명령이 든 인자는 원격 `openhue`에 인자 하나로 전달되었고 실행되지 않았습니다.
- **실행 확인**: 중계 경로로 `hue set room`을 실행해 방 하나의 밝기를 29%에서 60%로 바꿨다가 되돌렸습니다. `hue get light`가 두 값을 모두 보여 주었고, 다른 방의 조명은 바뀌지 않았습니다.
- **실행 확인**: `hue mcp`는 중계 경로에서 MCP `initialize`와 `tools/list` 요청에 응답했습니다. 자체 시험은 경로 확인 단계가 표준 입력에서 MCP 요청을 읽지 않는지 검사합니다.
- **실행 확인**: `hue-signal done`이 조명 2개를 초록색 80%로 바꾸고, 약 6초 뒤에 저장해 둔 색과 밝기로 되돌렸습니다. 새 Claude Code 프로세스에서 Stop 훅이 실행되었고, 조용한 시간대에는 스크립트가 기록만 한 줄 남겼습니다.
- **문서 기준**: 아직 시험하지 않은 것: 브리지 네트워크에서의 직접 경로, Claude Desktop이나 Cursor에 MCP를 등록한 사용, 장면 명령, 실제 승인 창에서 나오는 주황색 대기 신호입니다.

## 다음 단계

에이전트가 따르는 절차는 `SKILL.md`에, 경로를 고르는 방식은 `bin/hue`(약 45줄)에 있습니다. 조명 명령 자체는 openhue-cli(https://github.com/openhue/openhue-cli)의 것입니다. openhue-cli도 조명 제어용 에이전트 스킬을 직접 제공합니다. 집 네트워크 안에서만 쓴다면 그 스킬로 충분합니다. 이 저장소가 더하는 것은 직접 경로와 중계 경로 가운데 하나를 고르는 부분입니다.

<details>
<summary>근거 목록</summary>

[JSON](docs/showcase/sources.json)

- `ev-routes`: `SKILL.md`, L13–L21 (문서 기준)
- `ev-procedure`: `SKILL.md`, L36–L42 (문서 기준)
- `ev-commands`: `SKILL.md`, L44–L52 (문서 기준)
- `ev-pairing`: `SKILL.md`, L54–L61 (문서 기준)
- `ev-limits`: `SKILL.md`, L63–L67 (문서 기준)
- `ev-route-code`: `bin/hue`, L12–L17 (실행 확인)
- `ev-quote`: `bin/hue`, L18–L18 (실행 확인)
- `ev-relay-cfg`: `bin/hue`, L7–L10 (코드 확인)
- `ev-dispatch`: `bin/hue`, L41–L45 (실행 확인)
- `ev-selftest`: `bin/hue`, L31–L38 (실행 확인)
- `ev-gate`: `gates/verify_hue.sh`, L1–L17 (실행 확인)
- `ev-license`: `LICENSE`, L1–L3 (문서 기준)
- `ev-methods`: `SKILL.md`, L23–L34 (문서 기준)
- `ev-mcp`: `bin/hue`, L23–L24 (실행 확인)
- `ev-signal`: `bin/hue-signal`, L1–L45 (실행 확인)
- `ev-signal-doc`: `SKILL.md`, L69–L81 (문서 기준)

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
