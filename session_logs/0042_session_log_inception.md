# セッションログ #0042

> 日付: 2026-04-25
> セッション種別: タスク 0-12（natnet42 DHCP 応答喪失の調査）— **中間チェックポイント / 進行中（復旧未実施）**
> 対応フェーズ: 0（横断的タスク）
> 実施環境: 校舎 iMac + VirtualBox VM（`0417Inception_vm` / `Clone_Inception`）/ Ubuntu 22.04.5 LTS（両 VM）、ホスト OS Linux + zsh
> 開始: 2026-04-25 20:33（[`dev_docs/0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md) 作成時刻 21:03 から逆算 0.5h、ドライバー指示）
> 終了: 2026-04-25 21:03（[`dev_docs/0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md) の mtime）
> 実作業時間: 0.5h（ドライバー申告）
> 計画時間: 0.5h（突発的横断タスクのため計画＝実動扱い）
> 関連: [#0040](0040_session_log_inception.md)（レビュー実演環境準備、natnet42 採用元）／[`dev_docs/0424natnet42_adapter2_troubleshoot.md`](../dev_docs/0424natnet42_adapter2_troubleshoot.md)（前段の Adapter2=none 解決手順）

## このセッションで進めたこと（中間チェックポイント）

[`dev_docs/0424natnet42_adapter2_troubleshoot.md`](../dev_docs/0424natnet42_adapter2_troubleshoot.md) の Adapter2 設定復旧後も `enp0s8` の IPv4 が降ってこない問題について、切り分け・仮説確定・復旧手順整理・ペンディング報告書作成までを実施。**ホスト⇄ゲスト疎通復旧そのものは未実施**で、次セッション以降に持ち越す。

### 切り分け結果（確定事項）

- ホスト側 VM 設定（`VBoxManage showvminfo`）: `nic2=natnetwork` / `nat-network2=natnet42` / `cableconnected2=on`。Adapter2 設定は正常で [`0424natnet42_adapter2_troubleshoot.md`](../dev_docs/0424natnet42_adapter2_troubleshoot.md) の症状は再発していない。
- ゲスト側 NIC 認識: server / client 双方で `enp0s8` link UP・MAC 正常付与（例: server `08:00:27:9c:58:d0`）。`lspci` でも `00:08.0 Intel 82540EM` を確認。ドライバ・カーネル・リンク層は健全。
- DHCP 応答: `dhclient -v enp0s8`（server）・`nmcli connection up "Wired connection 2"`（client）双方で **`DHCPDISCOVER` を投げているが OFFER が返らない**（client 側は `dhcp4 (enp0s8): ip-config -> failed (reason 'ip-config-unavailable')`）。
- ホスト側 natnet42: `VBoxManage list natnetworks` で登録あり（`Network: 10.66.0.0/24` / `Gateway: 10.66.0.1` / `DHCP Server: Yes`）。本 VBoxManage バージョンでは `Enabled:` 行が出力されない仕様。
- ゲスト journal による時系列: 両 VM とも **2026-04-25 同日 01:22-01:39 に DHCP 取得成功**（`systemd-resolved[*]: enp0s8: ... DNS server list to: 10.66.0.1`）→ **同日 20:34-20:36 に reset**（`reset DNS server list` / `default route setting: no`）。

### 仮説（最有力）

**ホスト側の `VBoxNetDHCP --network natnet42` プロセスが何らかの理由で停止／応答停止状態になった**。

根拠: VM 設定・NIC・ドライバ・リンクすべて正常、ゲスト DHCP クライアントは正しく DISCOVER を投げている、natnet42 ネットワーク定義はホストに残存、過去には同設定で取得できていた、「同セッション中に動作停止」という時系列はホスト側プロセス問題と整合的。

副次仮説（保留）: VBoxNetDHCP のリース DB 破損 / ホスト側ファイアウォール・別プロセスによる UDP 67/68 奪取 / VirtualBox 本体状態異常。

### 成果物

- **新規**: [`dev_docs/0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md)（症状・切り分け・仮説・復旧 Step A〜F・本番までに決めること・関連リンク・一次資料）
- **更新**: [`dev_docs/0424natnet42_adapter2_troubleshoot.md`](../dev_docs/0424natnet42_adapter2_troubleshoot.md)（関連ドキュメント節に [`0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md) リンク追加）

## Spike 記録

- **Spike: ゲスト `enp0s8` link UP・MAC 正常でも `ip -4 a` に NIC が出ないのは IPv4 未取得が原因**
  - コマンド:
    ```bash
    ip -4 a                                  # enp0s8 出ない
    ip -br link / ip -br addr / ls /sys/class/net/  # enp0s8 link UP / IPv6 link-local のみ
    lspci | grep -i ether                    # 00:08.0 Intel 82540EM 認識
    ```
  - 結果: `enp0s8 UP 08:00:27:9c:58:d0 fe80::6be1:5f2:619f:4d16/64`。IPv4 アドレスが付かない限り `ip -4 a` は当該 NIC 行を出さない。
  - 解説: `ip -4 a` は IPv4 アドレスが 1 つでも付いた NIC のみリストする。「`ip -4 a` に出ない＝NIC 未認識」と早合点しないこと。NIC 自体の有無は `ip -br link` / `ls /sys/class/net/` / `lspci` で見る。**Inception レビューでも「NIC 認識」と「IP 付与」を別軸で説明できると安全**。

- **Spike: VBoxNetDHCP プロセス健康確認の 1 行コマンド**
  - コマンド:
    ```bash
    VBoxManage list natnetworks
    ps aux | grep -i VBoxNetDHCP | grep -v grep
    ```
  - 結果: `list natnetworks` は登録済み定義を返す（永続化された XML を読むのみ）。`ps aux | grep VBoxNetDHCP` は **実際に DHCP サーバープロセスが立っているか**を直接示す。今回は `list` で登録あり・`ps` 結果は未取得（次セッションで確認予定）。
  - 解説: VBox の `list natnetworks` は **設定が登録されているか**であって **DHCP サーバーが応答可能か** ではない。実プロセスは `VBoxNetDHCP --network <name>` 形で常駐するため、応答喪失の切り分けでは `ps` で確認するのが最短。

- **Spike: 1 セッション内で「動いていた」DHCP が止まった証跡は systemd-resolved ログから取れる**
  - コマンド:
    ```bash
    journalctl -u systemd-resolved --since "2026-04-25" --no-pager | grep enp0s8
    ```
  - 結果（要約）:
    - `Apr 25 01:22:00 ... enp0s8: Bus client set DNS server list to: 10.66.0.1`（client）
    - `Apr 25 01:39:49 ... enp0s8: Bus client set DNS server list to: 10.66.0.1`（server）
    - `Apr 25 20:34:42 ... enp0s8: Bus client reset DNS server list.`（client）
    - `Apr 25 20:35:59 ... enp0s8: Bus client reset DNS server list.`（server）
  - 解説: `systemd-resolved` は DHCP 由来の DNS 情報を受領／喪失するたびに journal に痕跡を残す。**両 VM がほぼ同時刻に reset されている**ことが、ゲスト個別問題ではなく**ホスト側 DHCP サーバー停止**仮説の強い裏付けになった。Inception 系の疎通障害切り分けの定番ログとして覚えておく。

## 現在のファイル状態

- 新規: [`session_logs/0042_session_log_inception.md`](0042_session_log_inception.md)（本ログ）
- 新規: [`dev_docs/0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md)
- 更新: [`dev_docs/0424natnet42_adapter2_troubleshoot.md`](../dev_docs/0424natnet42_adapter2_troubleshoot.md)（関連ドキュメント節にリンク追加のみ）
- 更新（ドライバー確認後にAIが追記）: [`dev_docs/inception_progress_snapshot.md`](../dev_docs/inception_progress_snapshot.md) B4 フェーズ 0 にタスク 0-12 行（進行中、実動 0.5h）追加。`phase_plan.md` の「完了済み」には追加しない（中間チェックポイント扱い、status_handling=Q ドライバー指示）。

## 次のセッションでやること

[`dev_docs/0425natnet42_dhcp_pending.md`](../dev_docs/0425natnet42_dhcp_pending.md) §[次セッション再開手順](../dev_docs/0425natnet42_dhcp_pending.md) を順に実施:

- **Step A.** 両 VM を powered off（ssh 不可なら `VBoxManage controlvm <name> acpipowerbutton` → 30秒待機 → `poweroff`）。
- **Step B.** `VBoxManage natnetwork modify --netname natnet42 --enable --dhcp on` → `stop` → `start` → `ps aux | grep VBoxNetDHCP` で natnet42 用プロセス起動を確認。
- **Step C.** Step B でプロセス立たなければ natnet42 を `remove` → 再 `add`。
- **Step D.** VM 起動 → `ip -4 a show enp0s8` で `10.66.0.x/24` 付与を確認。
- **Step E.** それでもダメなら VBox 関連プロセス／ホスト OS を再起動。
- **Step F.** `ping -c 2 10.66.0.<peer_ip>` で server ⇄ client の相互疎通確認。

復旧確認後、レビュー本番までに以下のドライバー判断:

- 静的 IP 化（natnet42 ポートフォワード or ゲスト netplan）による DHCP 喪失耐性の確保。
- 起動スクリプトに natnet42 のプロセス健康確認（`ps aux | grep VBoxNetDHCP`）を組み込み、レビュー 30 分前に実行する事前点検手順を [`dev_docs/0424eval_setup_runbook.md`](../dev_docs/0424eval_setup_runbook.md) に追記するか。

その後、本来の主戦場である **タスク 5-2（クリーンビルドテスト、`make re` でゼロから再構築）**（[#0041](0041_session_log_inception.md) の「次のセッションでやること」）に復帰する。

セッション開始時: `date '+%Y-%m-%d %H:%M'` を実行して開始時刻を記録。

## 未解決事項

- **natnet42 DHCP 応答喪失の本復旧**（最優先）。本セッション時点では Step A〜F 未実施で、ホスト⇄ゲスト疎通は不能のまま。
- **再発リスクの恒久対策方針**（静的 IP 化／事前点検手順／レビュー本番フォールバック）の最終決定。
- **再発の根本原因**: VBoxNetDHCP プロセスがなぜ 20:34-20:36 ごろに応答停止したか（手動操作・サスペンド・ホスト側プロセスクラッシュ・OOM 等）の特定は本セッションでは未着手。`journalctl --since "2026-04-25 20:30:00" --until "2026-04-25 20:40:00"` のホスト側ログ調査を Step A 前に取得しておくと再発時に有用。

## 一次資料（今回参照）

- [VBoxManage natnetwork](https://www.virtualbox.org/manual/ch08.html#vboxmanage-natnetwork)
- [VirtualBox Networking Modes (NAT Network)](https://www.virtualbox.org/manual/ch06.html#network_nat_service)
- [VBoxManage controlvm](https://www.virtualbox.org/manual/ch08.html#vboxmanage-controlvm)
- [NetworkManager nmcli connection](https://networkmanager.dev/docs/api/latest/nmcli.html)
- [isc-dhcp dhclient(8)](https://manpages.debian.org/bookworm/isc-dhcp-client/dhclient.8.en.html)
- [systemd-resolved(8)](https://www.freedesktop.org/software/systemd/man/systemd-resolved.html)

## 新しいチャット開始時のコピペ用指示文

```
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・全フェーズのタスク表・クイズ単独。任意）
- session_logs/0042_session_log_inception.md（タスク 0-12: natnet42 DHCP 応答喪失の調査・進行中）
- dev_docs/0425natnet42_dhcp_pending.md（症状・切り分け・復旧 Step A〜F）

今日やること:
1. natnet42 DHCP 応答喪失の本復旧（dev_docs/0425natnet42_dhcp_pending.md の Step A〜F を順に実施）
2. 復旧後、タスク 5-2（クリーンビルドテスト、`make re` でゼロから再構築）に復帰

セッション開始時刻の記録（ターミナルで実行し、結果をチャットに貼る）:
date '+%Y-%m-%d %H:%M'
```
