# VM再起動後のDockerコンテナ自動起動 設定ガイド

> 作成日: 2026-04-21
> 更新日: 2026-04-22（VirtualBox + Ubuntu 22.04 で実機検証、案 Y' 採用 → `session_logs/0036`）
> 対象: Inception課題（42Tokyo）
> 要件: 「コンテナはクラッシュ時に自動で再起動すること」（subject L60）

## 問題の概要

### 症状

`docker-compose.yml`に`restart: always`を設定しているにもかかわらず、VMを再起動するとコンテナが自動起動せず、以下の状態になる：

```
CONTAINER ID   IMAGE            STATUS                      NAMES
xxxxxxxxxxxx   srcs-nginx       Restarting (1) 5 sec ago    nginx
xxxxxxxxxxxx   srcs-wordpress   Exited (127) 1 min ago      wordpress
xxxxxxxxxxxx   srcs-mariadb     Exited (127) 1 min ago      mariadb
```

- `Exit 127`: 「コマンドが見つからない」エラー
- nginxは再起動を繰り返すが、wordpressが起動していないため毎回失敗

### 発生環境

| 環境 | ハイパーバイザ | ゲストOS | 共有フォルダパス | 検証状況 |
|------|---------------|----------|-----------------|---------|
| 自宅M2 Mac | VMware Fusion + Vagrant | bento/ubuntu-22.04 | `/vagrant` | **検証済み `#0032`**（案 X） |
| 校舎iMac | VirtualBox 7.0.26 | Ubuntu 22.04.5 (HWE kernel 6.8.0-107) | `/media/sf_inception` | **検証済み `#0036`**（案 Y'） |
| 校舎iMac | VirtualBox | Debian 12 (bookworm) | `/media/sf_inception` | 未検証（次セッション予定） |

## 原因分析

### 根本原因

**共有フォルダのマウントタイミング**が問題。

VM起動時の処理順序：

1. systemdがDockerデーモンを起動
2. Dockerが`restart: always`のコンテナを再起動しようとする
3. **この時点で共有フォルダがまだマウントされていない**
4. シークレットファイル（`./secrets/*.txt`）にアクセスできず、コンテナ起動失敗（Exit 127）

### なぜ`restart: always`だけでは不十分か

`restart: always`は**Dockerデーモンが正常に動作している状態**で、コンテナがクラッシュした場合に再起動するポリシー。

しかし、以下の条件がすべて揃わないと機能しない：
- Dockerデーモンが起動済み
- コンテナが参照するボリューム・シークレットが利用可能
- ネットワークが利用可能

VM再起動直後は、共有フォルダのマウントが完了していないため、これらの条件を満たさない。

### systemdの`RequiresMountsFor` / `Requires=<path>.mount` が効かない理由

VMware HGFSやVirtualBox Guest Additionsの共有フォルダは、標準的な`mount`コマンドではなく専用のカーネルモジュールでマウントされるため、systemdの`RequiresMountsFor`ディレクティブや`Requires=<path>.mount`では正しく依存関係を表現できない。

#### VirtualBox 環境での詳細（`#0036` で実測）

VirtualBox の vboxsf マウントは **`vboxadd-service.service` 内部で直接マウント処理**を行う（`vbsvcAutomounterMountIt`）。systemd は稼働中マウントを後追いで動的 unit 化するため、**サービス起動時点では `media-sf_inception.mount` unit が存在せず**、依存関係を declarative に書いても解決されない。

| 試した依存関係 | 結果 | 理由 |
|---|---|---|
| `Requires=media-sf_inception.mount` | 効かず | 起動時に unit が存在しない |
| `After=vboxadd-service.service` のみ | 不十分 | `Type=forking` で親が即終了、mount は子プロセスが非同期実行 |
| `ExecStartPre=/bin/bash -c 'until mountpoint -q ...'` | **有効** | マウント完了まで能動ポーリング |

#### 実測タイムライン（`#0036` 冷スタート）

```text
00:18:59  Starting vboxadd.service
00:19:01  kernel module ビルド失敗（既知副次問題、後述）
00:19:17  Successfully mounted 'inception' on '/media/sf_inception'
00:19:17  Starting inception.service  → ExecStartPre 即 exit 0
00:19:20  Finished inception.service  → 3 コンテナ Up
```

`vboxadd.service` 開始から mount 完了まで **約 18 秒** のギャップ。`After=docker.service` だけではこのギャップを越えられない。

## 解決策

### 方針

共有フォルダがマウントされるまで待機してから`docker compose up -d`を実行するsystemdサービスを作成する。

### 必要なファイル

1. **待機スクリプト**: `/usr/local/bin/inception-start.sh`
2. **systemdサービス**: `/etc/systemd/system/inception.service`

## 環境別セットアップ手順

### A. Vagrant + VMware Fusion（Ubuntu 22.04）

共有フォルダパス: `/vagrant`

```bash
# 1. 待機スクリプトを作成
sudo tee /usr/local/bin/inception-start.sh << 'EOF'
#!/bin/bash
# /vagrantがマウントされるまで最大60秒待機
for i in {1..60}; do
    if [ -d /vagrant/srcs ]; then
        cd /vagrant/srcs
        /usr/bin/docker compose up -d
        exit 0
    fi
    sleep 1
done
echo "Timeout waiting for /vagrant/srcs"
exit 1
EOF

sudo chmod +x /usr/local/bin/inception-start.sh

# 2. systemdサービスを作成
sudo tee /etc/systemd/system/inception.service << 'EOF'
[Unit]
Description=Inception Docker Compose
After=docker.service
Wants=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/inception-start.sh
ExecStop=/usr/bin/docker compose -f /vagrant/srcs/docker-compose.yml down

[Install]
WantedBy=multi-user.target
EOF

# 3. サービスを有効化
sudo systemctl daemon-reload
sudo systemctl enable inception.service

# 4. Dockerの自動起動も有効化（念のため）
sudo systemctl enable docker
```

### B-1. VirtualBox + Ubuntu 22.04 / Debian 12（案 X: 待機スクリプト方式、代替案）

共有フォルダパス: `/media/sf_inception`

> この方式は A（VMware 用）と対称形で、**スクリプト + unit の 2 ファイル構成**。VirtualBox では未検証。VirtualBox + Ubuntu 22.04 では **B-2（案 Y'）を推奨**。

```bash
# 1. 待機スクリプトを作成
sudo tee /usr/local/bin/inception-start.sh << 'EOF'
#!/bin/bash
# /media/sf_inceptionがマウントされるまで最大60秒待機
for i in {1..60}; do
    if [ -d /media/sf_inception/srcs ]; then
        cd /media/sf_inception/srcs
        /usr/bin/docker compose up -d
        exit 0
    fi
    sleep 1
done
echo "Timeout waiting for /media/sf_inception/srcs"
exit 1
EOF

sudo chmod +x /usr/local/bin/inception-start.sh

# 2. systemdサービスを作成
sudo tee /etc/systemd/system/inception.service << 'EOF'
[Unit]
Description=Inception Docker Compose
After=docker.service
Wants=docker.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/usr/local/bin/inception-start.sh
ExecStop=/usr/bin/docker compose -f /media/sf_inception/srcs/docker-compose.yml down

[Install]
WantedBy=multi-user.target
EOF

# 3. サービスを有効化
sudo systemctl daemon-reload
sudo systemctl enable inception.service

# 4. Dockerの自動起動も有効化（念のため）
sudo systemctl enable docker
```

### B-2. VirtualBox + Ubuntu 22.04（案 Y': ExecStartPre 方式、**推奨・検証済み `#0036`**）

共有フォルダパス: `/media/sf_inception`

**方針**:
- 外部スクリプトを作らず、systemd unit 内の `ExecStartPre` で `mountpoint -q` ポーリング。
- `WorkingDirectory` は使わず、`docker compose -f <絶対パス>` で chdir 問題を回避（`WorkingDirectory` は unit 起動の **起動前評価** で、未マウント時は `status=200/CHDIR` で失敗する）。

```bash
# 1. systemdサービスを作成（スクリプト不要）
sudo tee /etc/systemd/system/inception.service << 'EOF'
[Unit]
Description=Inception Docker Compose (VirtualBox + Ubuntu 22.04)
Requires=docker.service
After=docker.service vboxadd-service.service vboxadd.service

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStartPre=/bin/bash -c 'for i in {1..60}; do if mountpoint -q /media/sf_inception; then exit 0; fi; sleep 1; done; exit 1'
ExecStart=/usr/bin/docker compose -f /media/sf_inception/srcs/docker-compose.yml up -d
ExecStop=/usr/bin/docker compose -f /media/sf_inception/srcs/docker-compose.yml down

[Install]
WantedBy=multi-user.target
EOF

# 2. サービスを有効化
sudo systemctl daemon-reload
sudo systemctl enable inception.service

# 3. Dockerの自動起動も有効化（念のため）
sudo systemctl enable docker
```

**ポイント**:
- `mountpoint -q <dir>`: ディレクトリが mount point かどうかを正しく判定（`[ -d ... ]` は mount 前の空ディレクトリでも true になるため NG）。
- `After=vboxadd-service.service vboxadd.service`: 起動順序のヒント（これだけでは不十分、`ExecStartPre` と併用必須）。
- `Requires=media-sf_inception.mount` は **書かない**（起動時に unit が存在せず reload 失敗の原因になる）。

### B-1 / B-2 の選択基準

| 項目 | 案 X（B-1, 待機スクリプト） | 案 Y'（B-2, ExecStartPre） |
|---|---|---|
| 対象環境 | VMware Fusion（検証済み）/ VirtualBox（未検証） | VirtualBox + Ubuntu 22.04（検証済み） |
| ファイル数 | 2（スクリプト + unit） | 1（unit のみ） |
| 待機判定 | `[ -d <path>/srcs ]` | `mountpoint -q <path>` |
| chdir 挙動 | `cd` をスクリプト内で実行 | `-f <絶対パス>` で回避 |
| 可視性 | スクリプトで独立、ログ追いやすい | unit 内に内包、コンパクト |
| 検証済 | **VMware Fusion**（`#0032`） | **VirtualBox + Ubuntu 22.04**（`#0036`） |
| 推奨 | VMware / 移植性重視 | VirtualBox / シンプル重視 |

## 検証手順

### 1. 設定後の初回テスト

```bash
# サービスを手動で起動してエラーがないか確認
sudo systemctl start inception.service
sudo systemctl status inception.service

# コンテナの状態を確認
docker ps
```

### 2. VM再起動テスト

```bash
# VMをシャットダウン
sudo shutdown -h now
```

ホスト側でVMを起動後、SSHで接続：

```bash
# コンテナが自動起動しているか確認
docker ps

# すべてのコンテナがUpになっていれば成功
# CONTAINER ID   IMAGE            STATUS         NAMES
# xxxxxxxxxxxx   srcs-nginx       Up X seconds   nginx
# xxxxxxxxxxxx   srcs-wordpress   Up X seconds   wordpress
# xxxxxxxxxxxx   srcs-mariadb     Up X seconds   mariadb
```

### 3. サービスログの確認

```bash
# サービスの実行ログを確認
sudo systemctl status inception.service
journalctl -u inception.service --no-pager
```

## トラブルシューティング

### サービスがfailedになる場合

```bash
# 詳細なエラーを確認
journalctl -u inception.service --no-pager -n 50
```

よくある原因：
- 共有フォルダのパスが間違っている
- docker composeコマンドのパスが違う（`/usr/bin/docker`を確認）
- 60秒以内に共有フォルダがマウントされない（待機時間を延長）

### 待機時間を延長する場合

`/usr/local/bin/inception-start.sh`の`{1..60}`を`{1..120}`などに変更。

### コンテナがExited (127)のまま

1. 共有フォルダが正しくマウントされているか確認：
   ```bash
   ls -la /media/sf_inception/srcs/secrets/
   ```

2. docker-compose.ymlのシークレットパスを確認：
   ```bash
   docker compose -f /media/sf_inception/srcs/docker-compose.yml config
   ```

## 既知の副次問題: Guest Additions カーネルモジュールのビルド失敗（VirtualBox 固有）

`#0036` 検証時に `journalctl` で以下の警告を観測:

```text
vboxadd: This system is currently not set up to build kernel modules.
vboxadd: Please install the gcc make perl packages from your distribution.
kernel: vboxsf: Unknown parameter 'tag'
kernel: Running outdated vboxsf module without support for the 'tag' option?
```

**症状**: VirtualBox Guest Additions（7.0.26）の `/sbin/rcvboxadd setup` がカーネルモジュール再ビルドを試みるが、ゲスト VM に `gcc` / `make` / `perl` / `linux-headers-$(uname -r)` が不足してビルド失敗。既存の古いモジュールを再利用して mount 自体は成立しているが、`Unknown parameter 'tag'` 警告が出ており**将来の不安定化リスク**あり。

**応急修復手順**（`inception.service` 稼働後に実施推奨）:

```bash
sudo apt update
sudo apt install -y gcc make perl "linux-headers-$(uname -r)"
sudo /sbin/rcvboxadd setup
sudo /sbin/rcvboxadd reload
```

**注意**: `rcvboxadd reload` は vboxsf モジュールを再ロードするため、**共有フォルダが一時的にアンマウント→再マウント**される。`inception.service` 稼働中に実行するとコンテナが読み書き中のファイルに異常をきたす可能性があるため、事前に `docker compose down` してから実施するのが安全。

## 補足: `restart: always`の役割と既知の制約

### 意図された役割

この設定により、以下の2つの要件を満たす：

| 状況 | 対応する仕組み |
|------|---------------|
| VM再起動後の初回起動 | inception.service（本ガイドで設定） |
| コンテナのクラッシュ時の再起動 | `restart: always`（docker-compose.yml） |

`restart: always`は引き続き必要。コンテナが正常稼働中にクラッシュした場合の自動復旧を担う**想定**。

## 補足: `restart: always` の役割と `docker kill` の仕様

### 意図された役割

| 状況 | 対応する仕組み |
|------|---------------|
| VM再起動後の初回起動 | inception.service（本ガイドで設定） |
| コンテナのクラッシュ時の再起動 | `restart: always`（docker-compose.yml） |

`restart: always` は引き続き必要。コンテナが正常稼働中にクラッシュした場合の自動復旧を担う。

### `docker kill` と restart policy の関係（Docker 公式仕様）

`docker kill <container>`（デフォルト SIGKILL）は **Docker 1.13（2016）以降、restart policy を発動しない**。
Docker daemon はこれを「ユーザーによる明示的な停止」とみなし、内部フラグ
`HasBeenManuallyStopped=true` を立てて再起動をキャンセルする。
これは**設計上の仕様**であり、Ubuntu / Debian / macOS / Docker バージョンによらず同じ挙動。

一次資料（moby/moby issue tracker）:
- [#11065 Non-fatal signals break restart policies](https://github.com/moby/moby/issues/11065)（2015 起票、1.13.0 で部分修正）
- [#26464 Taking stop-signal into account when docker kill](https://github.com/moby/moby/pull/26464)（2016 マージ）
- [#41302 Signal breaks unless-stopped restart policy](https://github.com/moby/moby/issues/41302)（2020、現在も open）
- [#47792 docker kill prevents containers with unless-stopped restart policy to be started after reboot](https://github.com/moby/moby/issues/47792)（2024、現在も open）

### クラッシュ（subject L60 で求められる状況）は restart policy が発動する

| 「クラッシュ」の種類 | HasBeenManuallyStopped | restart 発動 |
|---|---|---|
| アプリ内部のセグフォ / exit 1 | false | ✅ |
| OOM Killer による強制終了 | false | ✅ |
| ホスト側からの `kill -9 <PID>` | false | ✅ |
| `docker kill <container>`（**API 経由**） | true | ❌（仕様） |
| `docker stop <container>` | true | ❌（仕様、正常） |

### 検証手段の推奨

`docker kill` は restart policy のテストに**不適切**。代わりに以下のいずれかを使う:

```bash
# 方式 A: ホスト側からコンテナ PID を直接 kill
PID=$(docker inspect mariadb --format '{{.State.Pid}}')
sudo kill -9 "$PID"

# 方式 B: コンテナ内から PID 1 を kill
docker exec mariadb kill -9 1

# 検証
docker inspect mariadb --format '{{.RestartCount}} {{.State.Status}}'
# 期待: 1 running（restart 発動済み）
```

### 過去の誤認の記録（2026-04-20〜22 に解消）

`session_logs/0030` Spike1 および `session_logs/0036` PoC 2 で
「Ubuntu 22.04 + VirtualBox + containerd 2.x で restart policy が不発」と記録していたが、
**`docker kill` で検証していたため仕様通りの挙動を見ていた**だけだった。
`session_logs/0037` の再検証（`sudo kill -9 <PID>` 方式）で Ubuntu 22.04 でも restart が正常発動することを確認済み。
→ Debian 12 移行 / containerd 1.7 ダウングレード / AppArmor 検証は**いずれも不要**。
## 関連ファイル

- `srcs/docker-compose.yml`: `restart: always`の設定
- `srcs/secrets/`: シークレットファイル（共有フォルダ内に配置）
- `/etc/systemd/system/inception.service`: VM起動時の自動起動サービス（git 管理外、VM 内に配置）
- `/usr/local/bin/inception-start.sh`: 共有フォルダ待機スクリプト（案 X / B-1 のみ）
- `session_logs/0032_session_log_inception.md`: VMware Fusion での案 X 検証
- `session_logs/0036_session_log_inception.md`: VirtualBox + Ubuntu 22.04 での案 Y' 検証
