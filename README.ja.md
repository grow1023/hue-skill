# hue-skill

Philips Hue の照明を言葉で操作する Claude Code スキルです。Hue Bridge までの経路を自動で選びます。家の中では Bridge に直接つなぎ、外出先では自宅のコンピューターを経由します。

[English](README.md) | [한국어](README.ko.md) | **日本語** | [简体中文](README.zh.md)

![hue-skill: 説明用の図であり、実際のアプリ画面ではありません](assets/ja/hero.png)

0.3.0 · MIT

## 使う理由

| | |
| --- | --- |
| 家でも外でも同じコマンド | `hue` は今のネットワークで Bridge が応答するかを確認します。応答すればこのコンピューターで `openhue` を実行します。応答しなければ、同じコマンドを SSH で中継ホスト上で実行します。どちらの場合も入力するコマンドは同じです。 |
| インターネットにポートを開けない | 外出先からは、すでに持っているコンピューターへ SSH で接続します。Tailscale などの閉じた接続が使えます。このスキルは Bridge のポートを外部に公開せず、Hue のクラウド API も使いません。Bridge のキーは各コンピューターの `openhue` 設定ファイルにだけ残ります。 |
| エージェントが従う決まった手順 | SKILL.md は Claude に、部屋・照明・シーンの名前を先に読み、読んだ名前だけを使い、変更後に状態をもう一度読むよう指示します。これにより部屋名の当て推量を防ぎ、実際の結果の報告を受けられます。 |

## クイックスタート

Philips Hue Bridge、bash・curl・ssh がある macOS（Linux では未テスト）、openhue CLI が必要です。以下のコマンドはターミナルに入力します。`openhue setup` は自宅のネットワークで実行し、案内が出たら Bridge のボタンを押します。外出先で使うには、Bridge と同じネットワークで常時起動しているコンピューターがもう 1 台必要です。そのコンピューターでも `openhue` をペアリングし、SSH キーで接続できるようにして、SSH ホスト名を `HUE_RELAY` に設定します。openhue のインストールコマンドは openhue プロジェクトのものです。変わっていた場合はそちらの README を確認してください。

```text
brew install openhue/cli/openhue-cli
git clone https://github.com/grow1023/hue-skill ~/.claude/skills/hue
openhue setup
bash ~/.claude/skills/hue/gates/verify_hue.sh
~/.claude/skills/hue/bin/hue status
```

ゲートは見つけた経路とともに `PASS verify_hue` を出力します。`hue status` は経路（`local`、`relay`、`none`）と、設定ファイルおよび中継ホストの状態を出力します。その後は Claude Code に照明の変更を頼むか、`hue get room` を実行します。

## 仕組み

`hue` は呼び出しごとに経路を一度だけ決め、受け取った引数をそのまま `openhue` に渡します。中継経路は、今のネットワークで Bridge が応答せず、中継ホストが設定されているときだけ使います。`HUE_ROUTE=local` または `HUE_ROUTE=relay` を指定すると確認を省きます。

![仕組み: 説明用の図であり、実際のアプリ画面ではありません](assets/ja/architecture.png)

### Bridge を確認

`hue` はこのコンピューターの `openhue` 設定から Bridge のアドレスを読み、1 秒の制限で Bridge に公開設定を問い合わせます。

### 経路を選ぶ

Bridge が応答すれば経路は `local` です。応答せず、中継ホストが SSH で応答すれば `relay` です。どちらも使えない場合、`hue` は終了コード 3 で止まり、再試行しません。

### openhue を実行

直接経路では、このコンピューターで `openhue` を実行します。中継経路では、引数を一つずつクォートして中継ホストの `openhue` を実行します。`hue mcp` も同じ経路で `openhue` の MCP サーバーを起動します。

## 活用例

### 言葉で頼む

Claude Code に「リビングを 40 パーセントにして」と伝えます。スキルが部屋の名前を読み、`hue set room "<room>" --on --brightness 40` を実行します。

### 外出先から照明を消す

別のネットワークにいるときは、同じ依頼が中継ホストを経由します。外出時に設定を変える必要はありません。

### どのクライアントからでも使う

Claude Code、シェルスクリプト、フックは `hue` をコマンドとして呼びます。`bin/hue-signal` は、Claude Code が承認を待つと指定した照明を短時間オレンジに、終わると緑にしてから元に戻します。Claude Desktop と Cursor はシェルコマンドを実行できないため、`hue mcp-config` の出力を MCP 設定に追加します。

![家でも外でも同じコマンド: 説明用の図であり、実際のアプリ画面ではありません](assets/ja/gallery-1.png)

![インターネットにポートを開けない: 説明用の図であり、実際のアプリ画面ではありません](assets/ja/gallery-2.png)

![エージェントが従う決まった手順: 説明用の図であり、実際のアプリ画面ではありません](assets/ja/gallery-3.png)

## 制約とプライバシー

- Hue Bridge が必要です。Bluetooth のみの電球は使えません。`openhue` を実行するコンピューターごとに、人が Bridge のボタンを 1 回押す必要があります。

- 外出先で使うには、Bridge のネットワークで常時起動している自分のコンピューターと、そこまでの閉じた接続（Tailscale や VPN）が必要です。このスキルはその接続を用意しません。中継の経路はリモートの PATH に `/opt/homebrew/bin` と `/usr/local/bin` を追加し、`openhue` がそこか既定の PATH にあることを前提とします。

- Bridge 1 台と中継ホスト 1 台だけを扱います。直接経路の確認は、`openhue` 設定ファイルで最初に出てくる IPv4 アドレスを読みます。

- Bridge のキーがあれば照明を操作できます。キーは各コンピューターの `~/.openhue/config.yaml` に残ります。このフォルダーにコピーしないでください。キーのような文字列がこのフォルダーにあるとゲートが失敗します。このスキルはクラウドサービスに何も送信しません。照明は実際の部屋を変えるため、SKILL.md はすべての照明を変更する前に対象を述べるようエージェントに指示します。

- Hue のクラウド Remote API は含みません。自宅に常時起動のコンピューターがなければ、外出先から Bridge に接続できません。

## 検証状況

- **実行確認済み**: ゲート `gates/verify_hue.sh` を実行し、終了コード 0 で終わりました。スクリプトの構文、セルフテスト、経路の出力、SKILL.md のフロントマター、フォルダーにキーのような文字列がないことを確認します。
- **実行確認済み**: Bridge のないネットワークで `hue` は中継の経路を選び、中継ホスト経由で `openhue version` が応答しました。空白、セミコロン、シェルコマンドを含む引数は、リモートの `openhue` に 1 つの引数として渡り、実行されませんでした。
- **実行確認済み**: 中継経路で `hue set room` を実行し、1 部屋の明るさを 29% から 60% に変えてから戻しました。`hue get light` は両方の値を表示し、別の部屋の照明は変わりませんでした。
- **実行確認済み**: `hue mcp` は中継経路で MCP の `initialize` と `tools/list` に応答しました。セルフテストは、経路確認が標準入力から MCP リクエストを読まないことを検査します。
- **実行確認済み**: `hue-signal done` は 2 つの照明を緑 80% にし、約 6 秒後に保存した色と明るさに戻しました。新しい Claude Code プロセスで Stop フックが実行され、静かな時間帯にはスクリプトはログを 1 行書くだけでした。
- **文書に記載**: まだテストしていないもの: Bridge のネットワーク上での直接経路、Claude Desktop や Cursor への MCP 登録、シーンのコマンド、実際の承認画面で出るオレンジの待機信号です。

## 次のステップ

エージェントが従う手順は `SKILL.md` に、経路を選ぶ仕組みは `bin/hue`（約 45 行）にあります。照明のコマンド自体は openhue-cli（https://github.com/openhue/openhue-cli）のものです。 openhue-cli も照明操作用のエージェントスキルを提供しています。自宅のネットワーク内だけで使うなら、そのスキルで十分です。このリポジトリが加えるのは、直接の経路と中継の経路のどちらかを選ぶ部分です。

<details>
<summary>根拠一覧</summary>

[JSON](docs/showcase/sources.json)

- `ev-routes`: `SKILL.md`, L13–L21 (文書に記載)
- `ev-procedure`: `SKILL.md`, L36–L42 (文書に記載)
- `ev-commands`: `SKILL.md`, L44–L52 (文書に記載)
- `ev-pairing`: `SKILL.md`, L54–L61 (文書に記載)
- `ev-limits`: `SKILL.md`, L63–L67 (文書に記載)
- `ev-route-code`: `bin/hue`, L12–L17 (実行確認済み)
- `ev-quote`: `bin/hue`, L18–L18 (実行確認済み)
- `ev-relay-cfg`: `bin/hue`, L7–L10 (コード確認済み)
- `ev-dispatch`: `bin/hue`, L41–L45 (実行確認済み)
- `ev-selftest`: `bin/hue`, L31–L38 (実行確認済み)
- `ev-gate`: `gates/verify_hue.sh`, L1–L17 (実行確認済み)
- `ev-license`: `LICENSE`, L1–L3 (文書に記載)
- `ev-methods`: `SKILL.md`, L23–L34 (文書に記載)
- `ev-mcp`: `bin/hue`, L23–L24 (実行確認済み)
- `ev-signal`: `bin/hue-signal`, L1–L45 (実行確認済み)
- `ev-signal-doc`: `SKILL.md`, L69–L81 (文書に記載)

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
