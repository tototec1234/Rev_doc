# VMレビュー実演セットアップRunbook（2台/3台対応）

## 目的

- レビュー時に **サーバーVM**（WordPress提供）と **クライアントVM**（閲覧/検証）を確実に分離する。
- 必要なら **3台目VM（ライブコーディング用クライアント）** を同時起動できる状態を再現する。
- このセッションで叩いた VM 系コマンドを、再実行可能な形で整理する（誤打鍵や重複実行は除外して正規化）。

## 前提（最終状態）

- サーバーVM: `0417Inception_vm`（hostname: `inception-server`）
- クライアントVM: `Clone_Inception`（hostname: `inception-client`）
- ネットワーク:
  - Adapter1: `NAT`
  - Adapter2: `NAT Network`（`natnet42`）
- NAT PF（ホスト側）:
  - server: `ssh=3322`, `https=443`, `nginx=8443`
  - client: `ssh=3323`, `https=444`, `nginx=8444`

---

## 1. 現状確認コマンド（ホスト側）

```bash
VBoxManage --version
VBoxManage list vms
VBoxManage list runningvms
VBoxManage showvminfo "0417Inception_vm" --machinereadable | grep -E '^nic2|^nat-network2|^Forwarding'
VBoxManage showvminfo "Clone_Inception" --machinereadable | grep -E '^nic2|^nat-network2|^Forwarding'
```

意味:
- `list vms/runningvms`: 登録済みVMと起動中VMの確認
- `showvminfo ... Forwarding`: ポート衝突の有無確認
- `nic2/nat-network2`: VM間疎通ネットワーク確認

ハマりどころ:
- `nic2="nat"` だと VM 間直通しづらい。`natnetwork` が必要。
- クローン直後は `Forwarding` が重複しやすい。

---

## 2. NAT Network 構成（ホスト側）

```bash
VBoxManage natnetwork add --netname natnet42 --network "10.66.0.0/24" --enable --dhcp on
VBoxManage modifyvm "0417Inception_vm" --nic2 natnetwork --nat-network2 natnet42 --cableconnected2 on
VBoxManage modifyvm "Clone_Inception" --nic2 natnetwork --nat-network2 natnet42 --cableconnected2 on
```

意味:
- `natnetwork add`: VM同士が見える共有セグメント作成
- `modifyvm --nic2 natnetwork`: Adapter2 を共有セグメントに接続

ハマりどころ:
- VM起動中だと設定が反映されない/拒否される場合がある（原則電源OFFで実施）。

---

## 3. ポートフォワード分離（ホスト側）

### server（既存）
```bash
VBoxManage showvminfo "0417Inception_vm" --machinereadable | grep -E '^Forwarding'
```

### client（重複を外す）
```bash
VBoxManage modifyvm "Clone_Inception" --natpf1 delete "ssh"
VBoxManage modifyvm "Clone_Inception" --natpf1 delete "https"
VBoxManage modifyvm "Clone_Inception" --natpf1 delete "nginx"
VBoxManage modifyvm "Clone_Inception" --natpf1 "ssh,tcp,127.0.0.1,3323,,22"
VBoxManage modifyvm "Clone_Inception" --natpf1 "https,tcp,127.0.0.1,444,,443"
VBoxManage modifyvm "Clone_Inception" --natpf1 "nginx,tcp,,8444,,443"
VBoxManage showvminfo "Clone_Inception" --machinereadable | grep -E '^Forwarding'
```

意味:
- `delete`: 既存衝突ルール削除
- `"name,tcp,hostip,hostport,,guestport"`: 転送ルール新規追加

ハマりどころ:
- `delete` を2回打つと `Invalid argument`（既に消えているだけ）。
- 1行に2コマンド混ぜるとエラー原因が見えなくなる。1行ずつ実行する。

---

## 4. VM起動/SSH（ホスト側）

```bash
VBoxManage startvm "0417Inception_vm" --type separate
VBoxManage startvm "Clone_Inception" --type separate
ssh -p 3322 torinoue@localhost   # server
ssh -p 3323 torinoue@localhost   # client
```

意味:
- `--type separate`: GUI分離起動
- `ssh -p`: VMごとにポートで接続先を固定

ハマりどころ:
- 両端末で同じ `-p` を使うと「別VM見てるつもりで同じVM」に入る。

---

## 5. ゲスト内ネットワーク/識別設定（VM内）

### IP確認
```bash
ip -4 a | grep -A2 enp0s8
```

### ホスト名分離
```bash
sudo hostnamectl set-hostname inception-server    # server側
sudo hostnamectl set-hostname inception-client    # client側
hostnamectl
hostname
```

### client側の名前解決（必須）
```bash
echo "10.66.0.5 torinoue.42.fr" | sudo tee -a /etc/hosts
sudo sed -i '/127\.0\.0\.1[[:space:]].*torinoue\.42\.fr/d' /etc/hosts
getent hosts torinoue.42.fr
```

意味:
- `torinoue.42.fr` を server IP に固定し、WordPress内部リンク遷移を成立させる。

ハマりどころ:
- `127.0.0.1 torinoue.42.fr` が残ると client 自分自身に向いて失敗。
- `/etc/hostname` にはホスト名のみ書く（`127.0.1.1 ...` は書かない）。

---

## 6. 疎通テスト（client側）

```bash
ping -c 3 10.66.0.5
curl -kI https://10.66.0.5
curl -kI https://torinoue.42.fr
```

成功条件:
- `ping` 応答あり
- `curl -kI` が HTTP レスポンス返す
- ブラウザで `https://torinoue.42.fr` 遷移可能

---

## 7. `srcs/vm/Makefile` 運用コマンド（ホスト側）

```bash
make -C srcs/vm list-vms
make -C srcs/vm list-running
make -C srcs/vm start VM=0417Inception_vm
make -C srcs/vm status VM=0417Inception_vm
make -C srcs/vm stop VM=0417Inception_vm
make -C srcs/vm stop-force VM=0417Inception_vm
make -C srcs/vm ip VM=0417Inception_vm
make -C srcs/vm ssh SSH_PORT=3322
make -C srcs/vm ssh SSH_PORT=3323
```

意味:
- VBoxManage操作を定型化し、レビュー中の打鍵ミスを減らす。

ハマりどころ:
- `make start VM=make status ...` のような誤連結は無効。1コマンドずつ打つ。

---

## 8. 3台目VM（ライブコーディング用クライアント）追加

### 8-1. クローン作成（GUI推奨）
- `0417Inception_vm` をフルクローン
- VM名例: `LiveCoding_Client`

### 8-2. Adapter2 を既存 `natnet42` へ接続
```bash
VBoxManage modifyvm "LiveCoding_Client" --nic2 natnetwork --nat-network2 natnet42 --cableconnected2 on
```

### 8-3. NAT PF を未使用ポートで追加
```bash
VBoxManage modifyvm "LiveCoding_Client" --natpf1 "ssh,tcp,127.0.0.1,3324,,22"
VBoxManage modifyvm "LiveCoding_Client" --natpf1 "https,tcp,127.0.0.1,445,,443"
VBoxManage modifyvm "LiveCoding_Client" --natpf1 "nginx,tcp,,8445,,443"
VBoxManage showvminfo "LiveCoding_Client" --machinereadable | grep -E '^Forwarding'
```

### 8-4. ゲスト内初期化
```bash
ssh -p 3324 torinoue@localhost
sudo hostnamectl set-hostname inception-client2
echo "10.66.0.5 torinoue.42.fr" | sudo tee -a /etc/hosts
sudo sed -i '/127\.0\.0\.1[[:space:]].*torinoue\.42\.fr/d' /etc/hosts
getent hosts torinoue.42.fr
```

ハマりどころ:
- クローン直後は machine-id/hosts 由来でIPや名前解決が混線しやすい。
- 3台目も client役限定なら Docker は起動しない（閲覧専用）。

---

## 9. 最終チェック（レビュー直前）

```bash
VBoxManage list runningvms
VBoxManage showvminfo "0417Inception_vm" --machinereadable | grep -E '^Forwarding'
VBoxManage showvminfo "Clone_Inception" --machinereadable | grep -E '^Forwarding'
VBoxManage showvminfo "LiveCoding_Client" --machinereadable | grep -E '^Forwarding'
```

- client1 ブラウザ: `https://torinoue.42.fr`
- client2 ブラウザ: `https://torinoue.42.fr`
- server 側で WordPress 稼働確認:
  ```bash
  docker compose -f /media/sf_inception/srcs/docker-compose.yml ps
  ```
