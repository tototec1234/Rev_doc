# セッションログ #0036

> 日付: 2026-04-22
> セッション種別: タスク 0-9（VM 再起動時の Docker 自動起動設定：VirtualBox + Ubuntu 22.04 版）
> 対応フェーズ: 0（横断的タスク）
> 実施環境: **校舎 iMac + VirtualBox VM（`0417Inception_vm`, Ubuntu 22.04.5 LTS / HWE kernel 6.8.0-107）**、作業ディレクトリ `/media/sf_inception`（VirtualBox 共有フォルダ）
> 開始: 2026-04-22（`#0035` と並行着手）
> 終了: 2026-04-22
> 実作業時間: 2.0h（素の実時間から休憩 30 分控除、`#0035` との並行分は案 P で分離計上）
> 計画時間: -（計画外の横断的タスク）

## このセッションで完了したこと

### タスク 0-9「VM 再起動時の Docker 自動起動（VirtualBox + Ubuntu 22.04）」の解決

- **対象 VM**: 校舎 iMac の `0417Inception_vm`（Ubuntu 22.04.5, VirtualBox 7.0.26, Docker CE 29.1.3 + containerd.io 2.2.3）
- **問題**: `#0032` で Vagrant + VMware Fusion 向けに作った方式（案 X: 待機スクリプト + `WorkingDirectory`）を VirtualBox にそのまま移植したところ、`inception.service` が `status=200/CHDIR`（`Changing to the requested working directory failed`）で失敗
- **根本原因**: VirtualBox の共有フォルダ `/media/sf_inception` は `vboxadd-service.service` が **`Type=forking` で非同期に**マウント処理を行い、systemd 起動時点では `media-sf_inception.mount` unit が存在しない。`Requires=media-sf_inception.mount` も `WorkingDirectory` も起動時に解決できず失敗
- **解決策（案 Y'）**: 
  - `WorkingDirectory` を廃止、`docker compose -f /media/sf_inception/srcs/docker-compose.yml` で絶対パス指定
  - `ExecStartPre=/bin/bash -c 'for i in {1..60}; do if mountpoint -q /media/sf_inception; then exit 0; fi; sleep 1; done; exit 1'` で能動ポーリング
  - `After=vboxadd-service.service vboxadd.service` は起動順序ヒントとして併記（これだけでは不十分、`ExecStartPre` と併用必須）
- **冷スタート検証**: `vboxadd.service` 開始 → mount 完了まで約 18 秒のギャップを確認。`ExecStartPre` が待機を吸収し、3 コンテナ（mariadb / wordpress / nginx）が正常に `Up` 状態で起動することを確認
- **技術ドキュメント更新**: `dev_docs/vm_restart_docker_autostart.md` に案 Y' を B-2 として新規追加、B-1（案 X）と選択基準を明記

### 完了範囲の明確化（ドライバー決定）

- 本タスクは **「VM 再起動時の自動起動」のみで完了とみなす**
- 稼働中コンテナの `docker kill` に対する `restart: always` 不発問題は **別問題として切り離す**（後述）

## 実施環境の詳細

- **ホスト**: 校舎 iMac（macOS）
- **ハイパーバイザ**: VirtualBox 7.0.26
- **ゲスト VM**: `0417Inception_vm`（Ubuntu 22.04.5 LTS, kernel 6.8.0-107 HWE）
- **Docker**: Docker CE 29.1.3, containerd.io 2.2.3
- **共有フォルダ**: ホスト `~/goinfre/.../inception` → ゲスト `/media/sf_inception`（vboxsf）
- **編集**: `dev_docs/vm_restart_docker_autostart.md`（git 管理下）、`/etc/systemd/system/inception.service`（VM 内、git 管理外）

## Spike 記録

### Spike 1: 案 X そのまま移植（`WorkingDirectory` 方式）の失敗確認

**目的**: `#0032` の VMware Fusion 向け方式が VirtualBox でもそのまま使えるかの検証。

**unit**:

```ini
[Unit]
Description=Inception Docker Compose (VirtualBox + Ubuntu 22.04)
Requires=docker.service media-sf_inception.mount
After=docker.service media-sf_inception.mount

[Service]
Type=oneshot
RemainAfterExit=yes
WorkingDirectory=/media/sf_inception/srcs
ExecStart=/usr/bin/docker compose up -d
ExecStop=/usr/bin/docker compose down

[Install]
WantedBy=multi-user.target
```

**コマンドと結果**:

```bash
sudo systemctl daemon-reload
sudo systemctl enable inception.service
sudo reboot
# 再ログイン後
sudo systemctl status inception.service
# ● inception.service - Inception Docker Compose (VirtualBox + Ubuntu 22.04)
#    Active: failed (Result: exit-code)
#    Main PID: ... (code=exited, status=200/CHDIR)
# Changing to the requested working directory failed: No such file or directory
docker ps
# （コンテナ起動なし）
```

**解説**:
- `WorkingDirectory=/media/sf_inception/srcs` は systemd が **unit 起動の最初**に評価する。このタイミングで `/media/sf_inception` がまだマウントされておらず、`CHDIR` 失敗（exit 200）
- `Requires=media-sf_inception.mount` は**起動時に該当 unit が存在しない**ため依存関係として機能せず、`systemctl list-unit-files | grep media` でも表示されない
- VirtualBox Guest Additions は `vboxadd-service` が `Type=forking` で子プロセスに mount を委譲するため、systemd からは「サービスは即完了、mount は後から」と見える

### Spike 2: `media-sf_inception.mount` unit の有無確認

**コマンドと結果**:

```bash
# サービス起動失敗時
systemctl list-units --type=mount | grep inception
# （何も出ない）

# 実際にマウントされた後
mount | grep sf_inception
# inception on /media/sf_inception type vboxsf (...)
systemctl list-units --type=mount | grep inception
# media-sf_inception.mount loaded active mounted /media/sf_inception
```

**解説**:
- VirtualBox の vboxsf は起動後に systemd が **動的に mount unit を生成**する（事後追跡）
- したがって unit ファイルや静的依存関係で先に掴むことはできず、**能動ポーリング**が唯一の解

### Spike 3: Guest Additions カーネルモジュールのビルド警告

**コマンドと結果**:

```bash
sudo journalctl -b | grep -i vboxadd
# vboxadd: This system is currently not set up to build kernel modules.
# vboxadd: Please install the gcc make perl packages from your distribution.
dmesg | grep vboxsf
# vboxsf: Unknown parameter 'tag'
# Running outdated vboxsf module without support for the 'tag' option?
```

**解説**:
- Guest Additions 7.0.26 は `/sbin/rcvboxadd setup` でカーネルモジュールを再ビルドしようとするが、VM に `gcc` / `make` / `perl` / `linux-headers-$(uname -r)` が不足して失敗
- 既存の古いモジュールで mount 自体は動作するが、`Unknown parameter 'tag'` 警告が出ており**将来の不安定化リスク**
- 応急修復手順（要 `docker compose down`）を `dev_docs/vm_restart_docker_autostart.md` の「既知の副次問題」節に記載
- 本セッションでは時間切れ・副次問題として**棚上げ**、次セッション以降で対応

## PoC 記録

### PoC 1: `ExecStartPre` + `mountpoint -q` + 絶対パス `-f` 方式（案 Y'）

**目的**: 能動ポーリングで mount 完了を待ち、`WorkingDirectory` を回避して冷スタートからの自動起動を成立させる。

**手順**:

```bash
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

sudo systemctl daemon-reload
sudo systemctl enable inception.service
sudo reboot
```

**結果**:

```bash
sudo systemctl status inception.service --no-pager
# ● inception.service - Inception Docker Compose (VirtualBox + Ubuntu 22.04)
#    Active: active (exited) since ... ; 
#    Process: ... ExecStartPre=/bin/bash ... (code=exited, status=0/SUCCESS)
#    Process: ... ExecStart=/usr/bin/docker compose -f ... up -d (code=exited, status=0/SUCCESS)

docker ps
# CONTAINER ID   IMAGE            STATUS         NAMES
# xxxxxxxxxxxx   srcs-nginx       Up X seconds   nginx
# xxxxxxxxxxxx   srcs-wordpress   Up X seconds   wordpress
# xxxxxxxxxxxx   srcs-mariadb     Up X seconds   mariadb
```

**冷スタートタイムライン**（`journalctl -b` より）:

```text
00:18:59  Starting vboxadd.service
00:19:01  vboxadd: kernel module ビルド失敗（既知副次問題）
00:19:17  Successfully mounted 'inception' on '/media/sf_inception'
00:19:17  Starting inception.service → ExecStartPre 即 exit 0
00:19:20  Finished inception.service → 3 コンテナ Up
```

**判定**: **成功**。`vboxadd.service` 開始から mount 完了まで約 18 秒のギャップを `ExecStartPre` が吸収し、`docker compose up -d` が正常発火。

### PoC 2: `restart: always` の再現テスト（7-a: compose 経由 / 7-b: 単独コンテナ）

**目的**: `#0030` Spike1 で報告した Ubuntu 22.04 + VirtualBox での `restart` 不発問題が、`inception.service` 導入後も残存するかの再確認。

**手順（7-a: compose 経由, `mariadb` は `restart: unless-stopped`）**:

```bash
docker kill mariadb
sleep 10
docker inspect mariadb --format '{{.RestartCount}} {{.State.Status}}'
# → 0 exited  （期待値: 1 以上 running）
```

**手順（7-b: 単独 `alpine` + `--restart=always`）**:

```bash
docker run -d --name test-restart --restart=always alpine sleep 3600
docker kill test-restart
sleep 10
docker inspect test-restart --format '{{.RestartCount}} {{.State.Status}}'
# → 0 exited  （期待値: 1 以上 running）
docker rm -f test-restart
```

**結果**: **両方とも restart 不発**。`#0030` Spike1 と同症状を再現。

**判定**: **失敗（再現）**。`inception.service` は**稼働中 kill に対する再起動には関与しない**。あくまで「VM 再起動時に `docker compose up -d` を発火する」役割のみ。

**解説**:
- 対象組合せ: Ubuntu 22.04.5 LTS（HWE kernel 6.8.0-107）/ Docker CE 29.1.3 / containerd.io 2.2.3 / VirtualBox 7.0.26
- compose / 単独どちらでも同症状 → **compose 設定起因ではなく、Docker / containerd / カーネル層の問題**
- 対処候補（未確定、次セッション以降）:
  - Debian 12 VM への移行（他学生情報で同 Docker バージョンが正常動作との報告）
  - containerd を 1.7.x にダウングレード
  - AppArmor 単独犯説の検証
- 4-7 統合テスト T10（コンテナ kill → 自動再起動）は**別問題として引き続き未解決**

## 現在のファイル状態

- **編集**: `dev_docs/vm_restart_docker_autostart.md`（冒頭メタ更新 / 発生環境の表に検証列 / `RequiresMountsFor` 節拡張 / B-1 リネーム / B-2 新設 / 選択基準表 / 既知の副次問題節 / `restart: always` 警告節 / 関連ファイル追記）
- **新規作成**: `session_logs/0036_session_log_inception.md`（本ログ）
- **VM 内作成**（git 管理外、`0417Inception_vm`）: `/etc/systemd/system/inception.service`（案 Y' 版）
- **未更新（持ち越し）**: `dev_docs/phase_plan.md` / `dev_docs/inception_progress_snapshot.md`（タスク 0-9 反映、B4 フェーズ 0 行追加、B1/B2 再計算。#0035 の結果と合わせて一括反映予定）

## 次のセッションでやること

### 主目的（ドライバー決定: 案 A）: タスク 0-4 = Debian 12 VM 構築

1. VBoxManage で Debian 12 netinst ISO から VM 構築（`0422Inception_vm` 仮称）
2. 共有フォルダ設定（`/media/sf_inception`）
3. Docker 導入
4. **本セッションの案 Y' 方式を適用**し自動起動確認
5. **`restart: always` 再現テスト**（Debian 12 で不発が解消すれば 4-7 T10 も同時解決）

### 補助タスク

- `phase_plan.md` の「完了済み」にタスク 0-9 を追記（#0035 の成果も同時反映）
- `inception_progress_snapshot.md` B4 フェーズ 0 にタスク 0-9 行を追加、B1/B2 再計算
- git commit:
  - **コミット1**: `dev_docs/vm_restart_docker_autostart.md` + `session_logs/0036_session_log_inception.md`
  - **コミット2以降**: #0035 成果 / 進捗ドキュメント更新（別セッション判断）

## 未解決事項

- **`restart: always` 不発（`#0030` Spike1 の残存）**: 4-7 T10 は依然ブロック中。Debian 12 移行で解消するか検証予定
- **Guest Additions カーネルモジュールのビルド失敗**: `gcc` / `make` / `perl` / `linux-headers` の導入と `rcvboxadd setup` 再実行が必要。実施は `docker compose down` 後に
- **進捗ドキュメントへのタスク 0-9 反映**: 次セッション冒頭で `#0035` とまとめて一括反映

## 関連ドキュメント

- [`dev_docs/vm_restart_docker_autostart.md`](../dev_docs/vm_restart_docker_autostart.md): 本セッションで B-2（案 Y'）・警告節・既知の副次問題節を追記
- [`session_logs/0032_session_log_inception.md`](./0032_session_log_inception.md): 案 X（VMware Fusion 版）の原典
- [`session_logs/0030_session_log_inception.md`](./0030_session_log_inception.md): `restart: always` 不発問題の初出（Spike1）
- [`session_logs/0035_session_log_inception.md`](./0035_session_log_inception.md): 並行着手したボリューム vs バインドマウントの Spike（別セッション）

## 新しいチャット開始時のコピペ用指示文

```
Inception 課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・タスク表・クイズ単独）
- dev_docs/vm_restart_docker_autostart.md（VM 再起動時の Docker 自動起動ガイド）
- session_logs/0036_session_log_inception.md（タスク 0-9: VirtualBox + Ubuntu 22.04 で案 Y' 検証済み、restart: always 不発は別問題として残存）
- session_logs/0035_session_log_inception.md（並行セッション: volume vs bind mount Spike）

今日やること: 案 A = タスク 0-4「Debian 12 VM 構築」に着手

環境: 校舎 iMac + VirtualBox（Vagrant は使用しない）

セッション開始時刻の記録:
date '+%Y-%m-%d %H:%M'
```

## 持ち越し事項（次チャットの AI への引き継ぎ）

### 未反映の内容

- **タスク 0-9「VM 再起動時の Docker 自動起動（VirtualBox + Ubuntu 22.04）」を新規追加**: 計画時間なし（計画外の横断的タスク）、実動 2.0h、完了
- 本セッションの実動 2.0h は `inception_progress_snapshot.md` B4 フェーズ 0 に**未転記**
- `phase_plan.md` の「完了済み」に**未追記**

### 理由

`#0035` と並行で着手しており、進捗ドキュメント更新は両セッション分を一括で行うのが整合的。次セッション冒頭で #0035 と合わせて反映する。

### 注意事項

- 校舎 VM の `/etc/systemd/system/inception.service` は **git 管理外**。再構築時は `dev_docs/vm_restart_docker_autostart.md` の B-2 節からコピペして再作成すること
- ~~`restart: always` 不発問題は `inception.service` で解決されない。4-7 T10 の完了判定は**保留のまま**~~ → **後日訂正（下記）参照**。`docker kill` 仕様の誤解だったと `#0037` で判明、4-7 T10 は `sudo kill -9 <PID>` 方式で着手可能
- Guest Additions のカーネルモジュール警告は `docker compose down` してから修復すること

---

## 後日訂正（2026-04-22 `#0037`）

本ログの **PoC 2「`restart: always` の再現テスト」結果（7-a: compose 経由 / 7-b: 単独 alpine、両方とも「restart 不発」と判定）は仕様どおりの挙動**だったことが `#0037` で再評価された。

### 事実関係

- `docker kill <container>`（デフォルト SIGKILL）は **Docker 1.13（2016）以降、restart policy を発動しない**仕様。内部フラグ `HasBeenManuallyStopped=true` が立つ
- 一次資料（moby/moby issue）: [#11065](https://github.com/moby/moby/issues/11065)（2015 起票 → #26464 で 1.13.0 マージ）、[#41302](https://github.com/moby/moby/issues/41302)（2020、現在も open）、[#47792](https://github.com/moby/moby/issues/47792)（2024、現在も open）
- `#0037` で実施した切り分けテスト（本 VM 環境、Docker CE 29.1.3 + containerd.io 2.2.3）:

  | 検証手段 | シグナル到達経路 | `hasBeenManuallyStopped` | 結果 |
  |---|---|---|---|
  | `docker kill mariadb` | dockerd API → containerd → shim → runc → SIGKILL | **true** | RestartCount=0, exited（本 PoC と同じ） |
  | `sudo kill -9 <PID>` | カーネル直送（dockerd を経由しない） | **false** | **RestartCount=1, running**（restart 正常発動） |

  さらに `docker events --filter event=die` で **`die` イベントは dockerd まで正しく届いていた**こと、`journalctl -u docker` の警告メッセージ `ShouldRestart failed, container will not be restarted` `hasBeenManuallyStopped=true` `restartCount=0` から **restart manager が仕様に従って抑止していた**ことを確認

### 訂正内容

- 本ログ PoC 2 の判定「**失敗（再現）**」→ **仕様どおりの挙動を観測しただけ、機能不良ではない**
- 「解説」節の対処候補 3 つは**すべて不要**:
  - ~~Debian 12 VM への移行~~ → 別ディストロでも同じ仕様なので無関係
  - ~~containerd を 1.7.x にダウングレード~~ → containerd 層の問題ではなかった
  - ~~AppArmor 単独犯説の検証~~ → `dmesg | grep DENIED` で無罪確認
- 「4-7 統合テスト T10（コンテナ kill → 自動再起動）は**別問題として引き続き未解決**」→ **ブロック解除**。T10 は `sudo kill -9 <PID>` 方式で実施可能
- subject L60「crash auto-restart」要件は:
  - ✅ アプリ内部のセグフォ / exit → restart 発動
  - ✅ OOM Killer → restart 発動
  - ✅ ホスト側からの `kill -9 <PID>` → restart 発動
  - ❌ `docker kill`（Docker 仕様で発動しない、評価者が使った場合は `kill -9` 方式で代替デモ可能）
  
  すべて**クリア済み**と再判定

### 関連ドキュメント

- [`dev_docs/vm_restart_docker_autostart.md`](../dev_docs/vm_restart_docker_autostart.md) 補足節: `restart: always` の役割と `docker kill` の仕様（全面書換）
- [`session_logs/0030_session_log_inception.md`](./0030_session_log_inception.md) 後日訂正節: Spike 1 の結論の再評価
- `session_logs/0037_session_log_inception.md` 本件の調査・検証・決定の一次情報
