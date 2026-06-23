# セッションログ #0037

> 日付: 2026-04-22
> セッション種別: タスク 0-10（`docker kill` 仕様再調査・restart 問題終結）
> 対応フェーズ: 0（横断的タスク）
> 実施環境: **校舎 iMac + VirtualBox VM（`0417Inception_vm`, Ubuntu 22.04.5 LTS）**、作業ディレクトリ `/media/sf_inception/srcs`（共有フォルダ）
> 開始: 2026-04-22 01:00
> 終了: 2026-04-22 02:10（JST、`date` 実測）
> 実作業時間: 1.0h
> 計画時間: -（計画外の横断タスク）

## このセッションで完了したこと

### タスク 0-10「`docker kill` 仕様再調査・restart 問題終結」

- **背景**: `#0030` Spike1・`#0036` PoC 2 で「`docker kill` 後に `restart: always` が発火しない」と記録され、Ubuntu 22.04 / containerd 2.x 起因と誤推論されていた
- **結論**: `docker kill` は **Docker 1.13（2016）以降の仕様**で `HasBeenManuallyStopped=true` となり restart policy を抑止する。Ubuntu / VirtualBox / containerd のバグではない
- **検証**（VM 内）:
  - `docker events --filter event=die` で `die`（exitCode=137）は dockerd に届いていることを確認
  - `sudo kill -9 <コンテナ PID>` では **RestartCount 増加・`running` に復帰**することを確認（`docker kill` との差は「API 経由かカーネル直送か」）
  - `journalctl -u docker` に `ShouldRestart failed` `hasBeenManuallyStopped=true` が出ることを確認
- **subject L60「クラッシュ時の自動再起動」**: OOM / セグフォ / `kill -9` 直送では発火する想定のため**要件クリア**と再判定。統合テスト T10 は **`sudo kill -9 <PID>` 方式**で実施可能（ブロック解除）
- **プロジェクト反映**:
  - `dev_docs/vm_restart_docker_autostart.md` 補足節の全面書換（ドライバー実施、教育的側面）
  - `dev_docs/phase_plan.md` 未確認事項の更新（ドライバー実施）
  - `dev_docs/inception_progress_snapshot.md` の A'/B1/B2/B4 更新、0-10 行確定、**本セッション実動 1.0h を反映**（AI 実施）
  - `session_logs/0030`・`0036` に後日訂正節を追記（AI 実施）
- **タスク 0-5（VBoxManage + Debian 12 ISO 手動構築）**: **中止**（案 a 確定）。旧版ガイドは学習履歴として `dev_docs/archive/vm_restart_docker_autostart_old.md` に退避

## Spike 記録

### Spike 1: `docker events` / shim / AppArmor の切り分け

**目的**: `die` が dockerd に届いているか、containerd 層の不具合かを切り分け。

**結果**:

- `docker events` に `container die`（exitCode=137）が記録される → dockerd はイベントを受信している
- `dmesg` に AppArmor `DENIED` は出ず、`docker-default` の STATUS load のみ
- `docker kill` 後、mariadb 用 `containerd-shim` は残らない（正常終了）

**解説**: 「event が届かない」仮説は却下。問題は restart manager の判断（手動停止扱い）側。

### Spike 2: `docker kill` vs `sudo kill -9 <PID>`

**目的**: API 経由の kill とホストから PID 直 kill で挙動差があるか確認。

**手順（例: mariadb）**:

```bash
docker inspect mariadb --format '{{.State.Pid}}'
sudo kill -9 <PID>
sleep 5
docker inspect mariadb --format '{{.RestartCount}} {{.State.Status}}'
```

**結果**: `1 running`（restart 発動）。

**解説**: `docker kill` は daemon が「手動停止」とマークする。`kill -9` はプロセスのみ終了させ、当該フラグは立たないため policy が発動する。

## PoC 記録

（本セッションでは新規 PoC なし。上記 Spike 2 が実質 PoC 相当。）

## 現在のファイル状態

- **新規作成**: `session_logs/0037_session_log_inception.md`（本ログ）
- **移動**: `dev_docs/vm_restart_docker_autostart_old.md` → `dev_docs/archive/vm_restart_docker_autostart_old.md`（T1 時点の旧版、学習履歴）
- **新規ディレクトリ**: `dev_docs/archive/`
- **更新（本セッション内・別担当含む）**: `dev_docs/inception_progress_snapshot.md`、`session_logs/0030_session_log_inception.md`、`session_logs/0036_session_log_inception.md`
- **更新（ドライバー担当）**: `dev_docs/vm_restart_docker_autostart.md`、`dev_docs/phase_plan.md`

## 次のセッションでやること

- タスク 4-7 統合テストの本体（T8〜T11）。**T10 は `sudo kill -9 <PID>` 方式**で実施
- タスク 0-4（Debian 移行）の**中止 or 保留**の最終ラベル付け（ドライバー判断）
- `phase_plan.md` の「完了済み」にタスク 0-10 を追記（ドライバー確認・指示後、運用ルール `.cursor/rules/scaffolding-workflow.mdc` 参照）
- git commit: `dev_docs/archive/`、`session_logs/0037`、スナップショット・セッションログ追記分をまとめて

## 一次資料（根拠リンク）

- [moby/moby #11065 — Non-fatal signals break restart policies](https://github.com/moby/moby/issues/11065)
- [moby/moby #26464 — Taking stop-signal into account when docker kill](https://github.com/moby/moby/pull/26464)
- [moby/moby #41302 — Signal breaks unless-stopped restart policy](https://github.com/moby/moby/issues/41302)
- [moby/moby #47792 — docker kill prevents unless-stopped from starting after reboot](https://github.com/moby/moby/issues/47792)

## 持ち越し事項（次チャットの AI への引き継ぎ）

- `phase_plan.md` の「完了済み」チェックに **タスク 0-10** を入れるかは**ドライバー確認後**に反映（`scaffolding-workflow.mdc` 運用）
- タスク 0-3 / 0-4 の EV・AC は従来どおり未完了分として別途更新
