# natnet42 DHCP 応答喪失（ペンディング報告）

## 発生日

2026-04-25（0424レビュー準備セッション中、[`0424natnet42_adapter2_troubleshoot.md`](./0424natnet42_adapter2_troubleshoot.md) 復旧後の継続調査で発覚）

## ステータス

**未解決 / ホスト⇄ゲスト疎通復旧はペンディング**。
当面のレビュー実演に必要な手順は明確化済み（後段 [次セッション再開手順](#次セッション再開手順) 参照）。

## 症状サマリ

- server VM (`0417Inception_vm` / SSH `localhost:3322`) と client VM (`Clone_Inception` / SSH `localhost:3323`) の双方で `enp0s8` link は UP・MAC は付与済み。
- しかし **両 VM とも `enp0s8` の IPv4 が未取得**（IPv6 link-local のみ）。
- 結果として `10.66.0.0/24` セグメントでの相互疎通が不能。

## 切り分け済み事項（今回新たに確定）

### 1. ホスト側 VM 設定はOK

```bash
VBoxManage showvminfo "0417Inception_vm" --machinereadable \
  | grep -E '^nic2|^nat-network2|^cableconnected2'
# nic2="natnetwork"
# nat-network2="natnet42"
# cableconnected2="on"
```

→ [`0424natnet42_adapter2_troubleshoot.md`](./0424natnet42_adapter2_troubleshoot.md) で対処した「Adapter2=none」状態は再発していない。

### 2. ゲスト側 NIC は認識済み

server / client 双方で:

```text
enp0s8           UP             08:00:27:9c:58:d0 <BROADCAST,MULTICAST,UP,LOWER_UP>
```

`lspci | grep -i ether` でも `00:08.0 Intel 82540EM` を確認。
ドライバ・カーネル認識・リンクアップまでは正常。

### 3. DHCP DISCOVER に応答が無い

server で手動 dhclient:

```text
DHCPDISCOVER on enp0s8 to 255.255.255.255 port 67 interval 3
DHCPDISCOVER on enp0s8 to 255.255.255.255 port 67 interval 5
（OFFER 返らない）
```

client (NetworkManager) でも:

```text
dhcp4 (enp0s8): activation: beginning transaction (timeout in 45 seconds)
device (enp0s8): state change: ip-config -> failed (reason 'ip-config-unavailable')
```

→ **gateway `10.66.0.1` の DHCP サーバから応答が無い**。

### 4. natnet42 自体は登録済み

```bash
VBoxManage list natnetworks
# Name:         natnet42
# Network:      10.66.0.0/24
# Gateway:      10.66.0.1
# DHCP Server:  Yes
# IPv6:         No
```

`Enabled:` フィールドは出ていないが、本 VBoxManage バージョンの仕様（[`0424natnet42_adapter2_troubleshoot.md`](./0424natnet42_adapter2_troubleshoot.md) §ハマりどころ参照）。

### 5. 過去には DHCP 取得できていた（同セッション内で機能停止）

ゲスト journal (`systemd-resolved`) より:

| VM | DHCP 取得成功時刻 | reset 時刻 |
| --- | --- | --- |
| server | `Apr 25 01:39:49`（DNS=10.66.0.1 受領） | `Apr 25 20:35:59` |
| client | `Apr 25 01:22:00`（DNS=10.66.0.1 受領） | `Apr 25 20:34:42` |

→ **同日 20:34-20:36 ごろに natnet42 の DHCP 応答が止まった**。VM 起動順や Adapter2 設定の問題ではない。

## 仮説（最有力）

**ホスト側の `VBoxNetDHCP --network natnet42` プロセスが何らかの理由で停止／応答停止状態になった**。

根拠:
- VM 設定・NIC・ドライバ・リンクは全て正常。
- ゲスト側 DHCP クライアント（`dhclient` / NetworkManager）は正しく DISCOVER を投げている。
- natnet42 ネットワーク定義はホスト側に残っている。
- 過去には同設定で取得できていた。
- 「同セッション中に動作停止」という時系列は、ホスト側プロセス側の問題と整合的。

副次仮説（保留）:
- VBoxNetDHCP の DHCP リース DB が破損
- ホスト OS 側ファイアウォール／別プロセスが UDP 67/68 を奪取
- VirtualBox 本体の状態異常（要 VBox 再起動 or ホスト再起動）

## ペンディング理由

- レビュー準備時間内に追加の VM 再起動／natnetwork 再構築を実施するリスクを避けた。
- 復旧手順は既に確定しており、再開時に順次実行できる状態。

## 次セッション再開手順

### Step A. 両 VM を powered off

ゲスト側で入れる場合:

```bash
sudo poweroff
```

入れない／応答しない場合はホスト側から:

```bash
VBoxManage controlvm "0417Inception_vm" acpipowerbutton
VBoxManage controlvm "Clone_Inception" acpipowerbutton
# 30秒待っても消えなければ強制
VBoxManage controlvm "0417Inception_vm" poweroff
VBoxManage controlvm "Clone_Inception" poweroff
VBoxManage list runningvms   # 空であること
```

### Step B. natnet42 DHCP プロセスを再起動

```bash
VBoxManage natnetwork modify --netname natnet42 --enable --dhcp on
VBoxManage natnetwork stop  --netname natnet42   # 失敗しても続行
VBoxManage natnetwork start --netname natnet42
ps aux | grep -i VBoxNetDHCP | grep -v grep
```

期待: `VBoxNetDHCP --network natnet42 ...` のプロセスが 1 行出る。
出ないなら Step C へ。

### Step C. natnet42 を再作成（Step B でプロセスが立たない場合）

```bash
VBoxManage natnetwork remove --netname natnet42
VBoxManage natnetwork add --netname natnet42 --network "10.66.0.0/24" --enable --dhcp on
VBoxManage natnetwork start --netname natnet42
VBoxManage list natnetworks
ps aux | grep -i VBoxNetDHCP | grep -v grep
```

### Step D. VM を起動して DHCP 取得確認

```bash
VBoxManage startvm "0417Inception_vm" --type separate
VBoxManage startvm "Clone_Inception"  --type separate
```

ssh ログイン後、両 VM で:

```bash
ip -4 a show enp0s8
# 期待: inet 10.66.0.x/24 ...
```

未取得なら手動再取得:

```bash
sudo dhclient -v enp0s8        # systemd-networkd 系（server）
# NetworkManager 系（client）
sudo nmcli connection up "Wired connection 2"
```

### Step E. それでも DHCP が取れない場合（最終手段）

1. ホスト OS で VirtualBox 関連プロセスを全停止して再起動:
   ```bash
   ps aux | grep -iE 'VBox|VirtualBox' | grep -v grep
   # 必要に応じ VBox GUI / VBoxSVC 等を再起動
   ```
2. ホスト OS 自体を再起動して VBox サービス全体を初期化。

### Step F. 相互疎通確認

```bash
# server -> client
ping -c 2 10.66.0.<client_ip>
# client -> server
ping -c 2 10.66.0.<server_ip>
```

レビュー想定 IP は server `10.66.0.5` / client `10.66.0.6`（[セッションログ #0040](../session_logs/0040_session_log_inception.md) §VMセットアップ最終状態 参照）。
DHCP リース順でズレる場合は `/etc/hosts` または netplan 静的 IP 化を検討（[`0424natnet42_adapter2_troubleshoot.md`](./0424natnet42_adapter2_troubleshoot.md) §ハマりどころ参照）。

## レビュー本番までに決めること

- **本トラブルの恒久対策方針**:
  - DHCP リース固定（natnet42 の `--port-forward-4` 系オプション or ゲスト側 netplan 静的 IP）
  - 起動スクリプト化（`make` ターゲットに natnet42 の存在＋プロセス確認を組み込み）
- **本トラブル再発時のフォールバック**:
  - ゲスト側を静的 IP 化しておけば DHCP 喪失の影響を切り離せる。
  - レビュー実演 30 分前に Step B / D を流す事前点検手順を `0424eval_setup_runbook.md` に追記する案。

## 関連ドキュメント

- [`0424natnet42_adapter2_troubleshoot.md`](./0424natnet42_adapter2_troubleshoot.md) — Adapter2=none 問題（解決済み・前段）
- [`0424eval_setup_runbook.md`](./0424eval_setup_runbook.md) — レビュー当日の全体セットアップ
- [`vm_review_setup_runbook.md`](./vm_review_setup_runbook.md) — 2台VM構成の正規手順
- [セッションログ #0040](../session_logs/0040_session_log_inception.md) — VM 2台運用構築（natnet42 採用経緯）

## 一次資料

- VBoxManage natnetwork: <https://www.virtualbox.org/manual/ch08.html#vboxmanage-natnetwork>
- VirtualBox Networking Modes (NAT Network): <https://www.virtualbox.org/manual/ch06.html#network_nat_service>
- VBoxManage controlvm: <https://www.virtualbox.org/manual/ch08.html#vboxmanage-controlvm>
- NetworkManager nmcli connection: <https://networkmanager.dev/docs/api/latest/nmcli.html>
- isc-dhcp dhclient(8): <https://manpages.debian.org/bookworm/isc-dhcp-client/dhclient.8.en.html>
