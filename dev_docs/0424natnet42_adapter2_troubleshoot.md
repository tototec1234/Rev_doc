# natnet42 Adapter2 未接続トラブルシューティング

## 発生日
2026-04-25（0424レビュー準備セッション中に発覚）

## 症状
server VM (`0417Inception_vm`) 内で `enp0s8` が存在しない。

```text
root@inception-server:/etc# ip link show enp0s8
Device "enp0s8" does not exist.
```

`ip -4 a` にも Adapter2 由来のインターフェースが出てこない（`lo` / `enp0s3` / `docker0` / `br-*` のみ）。
結果として client VM と同セグメント (`10.66.0.0/24`) で疎通できない。

## 原因
server VM の Adapter2 が `none`（無効）のままで、natnetwork `natnet42` に接続されていなかった。

ホスト側で確認:
```bash
VBoxManage showvminfo "0417Inception_vm" --machinereadable | grep -E '^nic2|^nat-network2|^cableconnected2'
# nic2="none"   ← これが原因
```

ゲストOSは起動時に Adapter2 NIC 自体を見つけられないため `enp0s8` を生成できない。

## 前提知識（概念整理）

- **VirtualBox NAT Network** (`natnetwork`): VM 同士が互いに見える共有セグメント。Adapter が `nat` 単体だと VM 間通信は基本できないので、VM間疎通には `natnetwork` が必要。
- **`VBoxManage modifyvm` の制約**: VM が `running` 状態のときは変更を受け付けない。ゲスト内 `reboot` では VirtualBox 視点では running のままなので拒否される。`poweroff`（ゲスト内 `sudo poweroff` / ホスト側 `controlvm poweroff`）で powered off 状態にする必要がある。
- **永続化**: `modifyvm` で書いた設定は `.vbox` XML に保存され、VM再起動をまたいでも維持される。natnetwork 自体もホスト側で永続登録される。毎回やり直し不要。

## 復旧手順（再発時に再実行可）

### 1. natnet42 登録状態を確認
```bash
VBoxManage list natnetworks
```
期待:
```
Name:         natnet42
Network:      10.66.0.0/24
Gateway:      10.66.0.1
DHCP Server:  Yes
...
```
無ければ:
```bash
VBoxManage natnetwork add --netname natnet42 --network "10.66.0.0/24" --enable --dhcp on
```
（既にあると `NATNetwork server already exists` エラー → 無視でOK）

### 2. 対象VMを poweroff
ゲスト内:
```bash
sudo poweroff
```
ホスト側で停止確認:
```bash
VBoxManage list runningvms
```
対象VMが一覧から消えていればOK。

### 3. Adapter2 を natnet42 に接続（ホスト側）
```bash
VBoxManage modifyvm "0417Inception_vm" \
  --nic2 natnetwork \
  --nat-network2 natnet42 \
  --cableconnected2 on
```

### 4. 反映確認
```bash
VBoxManage showvminfo "0417Inception_vm" --machinereadable \
  | grep -E '^nic2|^nat-network2|^cableconnected2'
```
期待:
```
nic2="natnetwork"
nat-network2="natnet42"
cableconnected2="on"
```

client 側も同様に確認（未設定なら同コマンドで適用）:
```bash
VBoxManage showvminfo "Clone_Inception" --machinereadable \
  | grep -E '^nic2|^nat-network2|^cableconnected2'
```

### 5. VM起動 → ゲスト内で enp0s8 確認
```bash
VBoxManage startvm "0417Inception_vm" --type separate
# ssh -p 3322 torinoue@localhost 等でログイン
ip -4 a
```
`enp0s8` に `10.66.0.x/24` が付与されていればOK。

もし NIC はあるが IP 未取得の場合:
```bash
sudo ip link set enp0s8 up
sudo dhclient enp0s8
ip -4 a show enp0s8
```

### 6. 相互疎通
```bash
# server から client へ
ping -c 2 10.66.0.<client_ip>
# client から server へ
ping -c 2 10.66.0.<server_ip>
```

## ハマりどころ

- **`reboot` では直らない**: ゲストOS再起動のみでは VirtualBox 側は running のまま。`modifyvm` は拒否される。必ず `poweroff`。
- **`grep 'Enabled'` が空でも問題なし**: 使用 VBoxManage バージョンによっては `list natnetworks` に `Enabled:` フィールドが出ない。`Name:` と `Network:` が揃っていれば登録済み。
- **DHCPリースのズレ**: `natnet42` DHCP は VM 起動順/MACで割当が変わる可能性。Runbookが `10.66.0.5` 固定前提なので、ズレたら `/etc/hosts` の修正 or ゲスト側 netplan で静的IP化を検討。
- **1行にコマンド連結しない**: `make start VM=make status ...` のように `modifyvm` オプションを詰め込み過ぎると失敗箇所が分かりにくい。1コマンドずつ。

## 関連ドキュメント
- [vm_review_setup_runbook.md (inception_test)](../../TEST/inception_test/dev_docs/vm_review_setup_runbook.md) — 2台/3台VM構成の正規手順（本ドキュメントはその §2 の未実施部の補完）
- [0424eval_setup_runbook.md](./0424eval_setup_runbook.md) — レビュー当日の全体セットアップ
- [0425natnet42_dhcp_pending.md](./0425natnet42_dhcp_pending.md) — 本問題復旧後に発覚した別症状（natnet42 DHCP 応答喪失・ペンディング）

## 一次資料
- VBoxManage modifyvm (networking): <https://www.virtualbox.org/manual/ch08.html#vboxmanage-modifyvm>
- VBoxManage natnetwork: <https://www.virtualbox.org/manual/ch08.html#vboxmanage-natnetwork>
- VirtualBox Networking Modes (NAT Network): <https://www.virtualbox.org/manual/ch06.html#network_nat_service>
