# セッションログ #0032

> 日付: 2026-04-21
> セッション種別: タスク 0-6（VM再起動時のDocker自動起動設定）
> 対応フェーズ: 0（横断的タスク）
> 開始: 2026-04-21 12:00
> 終了: 2026-04-21 14:26
> 実作業時間: 2.0h
> 計画時間: -（計画外の横断的タスク）

## このセッションで完了したこと

### VM再起動後のDockerコンテナ自動起動問題の解決

- **問題**: `restart: always`を設定しているのに、VM再起動後にコンテナが`Exited (127)`で停止し自動起動しない
- **原因特定**: 共有フォルダ（`/vagrant`）がマウントされる前にDockerがコンテナを起動しようとし、シークレットファイルにアクセスできず失敗
- **解決策実装**: 
  1. 待機スクリプト `/usr/local/bin/inception-start.sh`（共有フォルダのマウント完了を最大60秒待機）
  2. systemdサービス `/etc/systemd/system/inception.service`（Docker起動後に`docker compose up -d`を実行）
- **検証完了**: VM再起動後、全3コンテナ（mariadb, wordpress, nginx）が自動起動することを確認

### 技術ドキュメント作成

- `dev_docs/vm_restart_docker_autostart.md` を新規作成
- 内容: 問題の概要、原因分析、解決策、環境別セットアップ手順（Vagrant + VMware Fusion / VirtualBox + Ubuntu/Debian）、検証手順、トラブルシューティング

## Spike記録

### Spike 1: `restart: always`がVM再起動後に機能しない原因調査

**コマンド**:

```bash
docker ps -a
# CONTAINER ID   IMAGE            STATUS                      NAMES
# xxxxxxxxxxxx   srcs-nginx       Restarting (1) 5 sec ago    nginx
# xxxxxxxxxxxx   srcs-wordpress   Exited (127) 1 min ago      wordpress
# xxxxxxxxxxxx   srcs-mariadb     Exited (127) 1 min ago      mariadb

docker logs mariadb
# （正常シャットダウンのログのみ、再起動後の新規ログなし）
```

**結果**: 
- `Exit 127`は「コマンドが見つからない」エラー
- mariadb/wordpressのログに再起動後の新規エントリがない = Dockerが起動を試みていない、または即座に失敗

**解説**:
- VM起動時、Dockerデーモンは共有フォルダ（`/vagrant`）がマウントされる前に起動
- シークレットファイル（`./secrets/*.txt` → `/vagrant/srcs/secrets/*.txt`）にアクセスできず、コンテナ起動失敗
- `restart: always`は「コンテナがクラッシュした時」の再起動であり、「ファイルがない状態での起動失敗」は対象外

### Spike 2: systemd `RequiresMountsFor`の効果検証

**コマンド**:

```bash
sudo mkdir -p /etc/systemd/system/docker.service.d
sudo tee /etc/systemd/system/docker.service.d/override.conf << 'EOF'
[Unit]
RequiresMountsFor=/vagrant
EOF
sudo systemctl daemon-reload
# VMを再起動して検証
```

**結果**: 効果なし。コンテナは依然として`Exited (127)`

**解説**:
- VMware HGFS（共有フォルダのマウント機構）は標準的な`mount`ではなく専用カーネルモジュールでマウント
- systemdの`RequiresMountsFor`はこれを正しく検出できない
- VirtualBox Guest Additionsの共有フォルダも同様の問題が予想される

### Spike 3: inception.service（初回版）の失敗原因

**コマンド**:

```bash
sudo systemctl status inception.service
journalctl -u inception.service --no-pager
```

**結果**:

```
inception.service: Changing to the requested working directory failed: No such file or directory
inception.service: Failed at step CHDIR spawning /bin/sleep: No such file or di...
```

**解説**:
- `WorkingDirectory=/vagrant/srcs`がサービス起動時点で存在しない
- systemdは`ExecStartPre`の前に`WorkingDirectory`をチェックするため、sleepでの待機が機能しない
- 解決: `WorkingDirectory`を使わず、スクリプト内で待機＆ディレクトリ移動する方式に変更

## PoC記録

### PoC 1: 待機スクリプト + systemdサービスによる自動起動

**目的**: 共有フォルダのマウント完了を待ってから`docker compose up -d`を実行する仕組みの検証

**手順**:

```bash
# 待機スクリプト作成
sudo tee /usr/local/bin/inception-start.sh << 'EOF'
#!/bin/bash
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

# systemdサービス作成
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

sudo systemctl daemon-reload
sudo systemctl enable inception.service

# VM再起動
sudo shutdown -h now
# ホストで vagrant up
```

**結果**: **成功**

```bash
vagrant ssh
docker ps
# CONTAINER ID   IMAGE            STATUS         NAMES
# d519ff93f012   srcs-nginx       Up 16 seconds  nginx
# 271c46e37d3a   srcs-wordpress   Up 20 seconds  wordpress
# c4c1f61c9dd0   srcs-mariadb     Up 20 seconds  mariadb
```

**判定**: **成功**。VM再起動後、3コンテナすべてが自動起動した

## 現在のファイル状態

- **新規作成**:
  - `dev_docs/vm_restart_docker_autostart.md`（VM再起動時のDocker自動起動設定ガイド）
  - `session_logs/0032_session_log_inception.md`（本ログ）
- **VM内作成**（Vagrant + VMware Fusion環境）:
  - `/usr/local/bin/inception-start.sh`
  - `/etc/systemd/system/inception.service`

## 次のセッションでやること

### 主目的: タスク 0-5「VBoxManage + Debian 12 ISO 手動構築」の継続

1. Debian 12 netinst ISO の入手 → `~/goinfre/iso/` に配置
2. `VBoxManage` で VM 定義・構築
3. Docker 導入、Spike1 最小再現テスト（restart発火確認）
4. **本セッションの成果（vm_restart_docker_autostart.md）を適用**: VirtualBox + Debian 12 環境用の設定（共有フォルダパス: `/media/sf_inception`）

### 補助タスク

- `phase_plan.md` / `inception_progress_snapshot.md` の更新（タスク 0-6 追加、B4 に行追加、B1/B2 再計算）
- git commit（本セッションの成果物）

## 未解決事項

- VirtualBox + Ubuntu/Debian での検証は未実施（本セッションは Vagrant + VMware Fusion のみ）
- `vm_restart_docker_autostart.md` の VirtualBox 向け手順は未検証（次セッションで検証予定）

## 関連ドキュメント

- [`dev_docs/vm_restart_docker_autostart.md`](../dev_docs/vm_restart_docker_autostart.md): 本セッションで作成した技術ガイド

## 新しいチャット開始時のコピペ用指示文

```
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・タスク表・クイズ単独）
- session_logs/0032_session_log_inception.md（タスク0-6: VM再起動時のDocker自動起動設定、Vagrant + VMware Fusion環境で解決）

今日やること: タスク 0-5「VBoxManage + Debian 12 ISO 手動構築」の継続

環境: 校舎 iMac + VirtualBox（Vagrant は使用しない）

セッション開始時刻の記録:
date '+%Y-%m-%d %H:%M'
```

## 持ち越し事項（次チャットの AI への引き継ぎ）

### 未反映の内容

- **タスク 0-6「VM再起動時のDocker自動起動設定」を新規追加**: 計画時間なし（計画外の横断的タスク）、実動 2.0h、完了
- 本セッションの実動 2.0h は `inception_progress_snapshot.md` B4 フェーズ 0 に**未転記**
- `phase_plan.md` の「完了済み」に**未追記**

### 理由

ドライバーの指示により、`phase_plan.md` / `inception_progress_snapshot.md` の更新は**校舎で行う**。本セッション（自宅環境）では更新しない。

### 次チャット（校舎作業時）でやること（進捗ドキュメント更新）

1. `phase_plan.md` の「完了済み」にタスク 0-6 を追加:
   ```
   - [x] タスク 0-6: VM再起動時のDocker自動起動設定（実動 2.0h）→ `dev_docs/vm_restart_docker_autostart.md`、`session_logs/0032_session_log_inception.md`
   ```
2. `inception_progress_snapshot.md` B4 フェーズ 0 にタスク 0-6 の行を追加
3. B1・B2 の再計算（タスク BAC 増分を反映）
4. VirtualBox + Debian 12 環境で `vm_restart_docker_autostart.md` の手順を適用・検証
