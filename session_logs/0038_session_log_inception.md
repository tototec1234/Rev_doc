# セッションログ #0038

> 日付: 2026-04-22
> セッション種別: タスク 4-7（統合テスト）— **完了**
> 対応フェーズ: 4
> 実施環境: **校舎 iMac + VirtualBox VM（`0417Inception_vm`）**、**Ubuntu 22.04.5 LTS**（`lsb_release` 確認）／`ssh -p 3322` 経由。作業ディレクトリ `/media/sf_inception/srcs`（共有フォルダ）
> 開始: 2026-04-22 16:24（終了 1.0h 前に合わせて記録）
> 終了: 2026-04-22 17:24（JST、`date` 実測: Wed Apr 22 05:24:31 PM JST 2026）
> 実作業時間: 1.0h
> 計画時間: 3h（タスク 4-7 本体。事前 Spike `#0035` は 0.5h を別途 4-7 実動に含む）
> 関連: `#0030`（T1〜T7 合格・同一テスト定義）・`#0037`（T10 は `docker kill` 不適・`sudo kill -9 <PID>` で検証可）

## このセッションで完了したこと

### タスク 4-7「統合テスト」

- **T1〜T7**は `#0030` で**合格済み**（本セッションで再掲のための前提確認程度）。**T8〜T11**（後半）を** Ubuntu 上でやり直し**、**すべて合格**。
- **T10（`restart: always`）**: **`docker kill` は使わない**（`#0037`）。`docker inspect … '{{.State.Pid}}'` → **`sudo kill -9 <PID>`** により、コンテナの自動再起動を確認。
- **T11（ボリューム／secret）**: `docker volume ls` で `srcs_mariadb_data` / `srcs_wordpress_data` 等。`docker inspect` の `Mounts` により、**`Type: volume`（例: `/var/lib/mysql`, `/var/www/html`）**と、**`Type: bind` の `/run/secrets/…`（compose file secrets）**を区別可能であることを記録。USER_DOC 用表形式メモ用。

## Spike / PoC 記録

本セッションでは新規なし。関連する先行記録:

- [#0030](0030_session_log_inception.md) — 統合テスト T1〜T7、当時の T8〜T11 状況
- [#0035](0035_session_log_inception.md) — タスク 4-7 事前 Spike（volume vs bind、`docker volume ls`）
- [#0037](0037_session_log_inception.md) — `docker kill` と restart policy、T10 は `sudo kill -9 <PID>` で検証

## 次のセッションでやること

- フェーズ 5: **タスク 5-1**（Makefile）から
- 任意: `quizzes/0400_compose_secrets_post_quiz_inception.md`、タスク 0-4 ラベル、git commit（ドライバー判断）

## 一次資料

- [#0030](0030_session_log_inception.md) — 統合テスト T1〜T7 定義
- [#0035](0035_session_log_inception.md) — 4-7 事前 Spike（volume / bind）
- [#0037](0037_session_log_inception.md) — `docker kill` / restart、補足 [`dev_docs/vm_restart_docker_autostart.md`](../dev_docs/vm_restart_docker_autostart.md)

## 新しいチャット開始時のコピペ用指示文

`dev_docs/phase_plan.md` の「セッション開始時（AIへの指示文テンプレート）」を、本セッション文脈で埋めたもの。次チャットの冒頭に貼る。

```
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・全フェーズのタスク表・クイズ単独。任意）
- session_logs/0038_session_log_inception.md（タスク 4-7 完了・T8〜T11・校舎 VM 検証の要約）

今日やること: タスク 5-1（Makefile 作成）— `all`(=up), `up`, `down`, `down-v`, `re` 等

環境: 校舎 iMac + VirtualBox `0417Inception_vm`（Ubuntu 22.04.5）／`ssh` 例: `ssh -p 3322 torinoue@localhost`、作業は VM 内 `/media/sf_inception/srcs` 想定

セッション開始時刻の記録（ターミナルで実行し、結果をチャットに貼る）:
date '+%Y-%m-%d %H:%M'
```
