# セッションログ #0030

> 日付: 2026-04-20
> セッション種別: タスク 4-7（統合テスト）— **未完了、Docker restart 問題の Spike**
> 対応フェーズ: 4（＋フェーズ 7 に関わる移行議論）
> 開始: 2026-04-20 11:18
> 終了: 2026-04-20 19:00（終了時刻を記録して埋める）
> 実作業時間: 4.0h（中断 13:03〜16:43 17:30~18:30+ 作業時間断続分を控除した概算、0.5h 切り上げ）
> 計画時間: 3h（タスク 4-7）

## このセッションで完了したこと

### T1〜T7（統合テスト前半）すべて合格
- T1: 3コンテナ起動（`docker compose up --build -d`）
- T2: `https://torinoue.42.fr` と `https://localhost:443` で HTTP 200
- T3: TLSv1.3 / TLS_AES_256_GCM_SHA384 確認
- T4: `wp db check` 全テーブル OK + `wp core is-installed` 成功
- T5: `boss42`(administrator) + `wpeditor`(editor) 存在確認
- T6: `docker inspect` に平文パスワード漏洩なし（Mount パス名のみ露出）
- T7: `/run/secrets/{db_password, db_root_password, wp_admin_password, wp_editor_password}` 配置確認

### T8〜T11 未達成（本セッションでは到達不能と判明）
- Ubuntu 22.04 VirtualBox 環境で `restart: always` / `unless-stopped` が機能せず、ブロック

## Spike記録

### Spike 1: Docker restart policy が Ubuntu 22.04 で不発する問題

**コマンド（最小再現）:**

\`\`\`bash
docker run -d --restart=always --name testX alpine:3.21 sh -c 'while true; do sleep 1; done'
sleep 3 && docker kill testX && sleep 5
docker ps -a --filter name=testX
\`\`\`

**結果（3 つの組合せで全滅）:**

| # | Docker | containerd | 結果 |
|---|--------|------------|------|
| 1 | Docker CE 29.4.0 | containerd.io 2.2.3 | `Exited (137)` のまま、restart_count=0 |
| 2 | Docker CE 28.5.0（downgrade） | containerd.io 2.2.3（据え置き） | 同上 |
| 3 | Ubuntu docker.io 29.1.3 | Ubuntu containerd 2.2.1 | 同上 |

**`docker events` 観測:** `kill` → `die`（exitCode=137）までは出るが、続く `start`/`restart` イベントが**一切出ない**。`.State.Restarting=false`、`.RestartCount=0`。`journalctl -u docker` も restart 関連の記録なし（ただし daemon 自体は稼働）。

**解説:**
- `docker kill` は SIGKILL 送出で exit 137。**`unless-stopped` / `always` はいずれも非ゼロ exit で再起動を発動すべき**
- 本環境では restart manager が発動せず、コンテナは Exited のまま放置される
- 共通項は **containerd 2.x 系**。Ubuntu 22.04 のリポジトリから入手できる containerd は 2.x のみ
- **他学生情報**: 同 compose を **Debian 上で Docker 29.x + containerd 2.x** にて運用、restart 正常動作
- **原因の当たり**: Ubuntu 22.04 HWE カーネル（6.8.0-107）と containerd 2.x／VirtualBox 環境の組合せに固有の問題。AppArmor 単独犯説は未検証のまま撤収

**Inception での影響・レビュー説明ポイント:**
- 課題書 L60「コンテナはクラッシュ時に自動で再起動」は必須要件
- 現 VM ではこれを満たせないため、**Debian VM に移行して検証**する
- 提出先の校舎環境は別 VM なので、そちらで再現しないかも別途確認が必要

## PoC記録

（本セッションでは採用なし）

## 現在のファイル状態

- **更新:** `srcs/docker-compose.yml`（`restart: unless-stopped` → `restart: always`、原因切り分けのため変更。Debian 移行後に要再検討）

## 次のセッションでやること

### 主目的: Debian 12 (bookworm) VM 構築 + タスク 4-7 完了

1. VirtualBox + Vagrant で `debian/bookworm64` を `vagrant up`
2. provision: Docker 公式 apt リポジトリから `docker-ce docker-ce-cli containerd.io docker-compose-plugin`
3. `/media/sf_inception` 相当で既存 `srcs/` を共有（または `vagrant rsync`）
4. **最小再現テスト（Spike 1 の再現コマンド）を最初に実行** → restart 機能を validate
5. 通ったら `docker compose up --build -d` → T8〜T11 を上から順に実行
6. すべて合格したらタスク 4-7 完了宣言、phase_plan / progress_snapshot 更新

### 補助
- 自宅 M2 Mac 側 Vagrantfile の Debian 化検討（`bento/debian-12-arm64` 等）
- **セッション開始時刻の記録**: `date '+%Y-%m-%d %H:%M'` を実行し結果を貼る

## 未解決事項

- AppArmor 単独犯説の検証（今回は時間制約で撤収）
- 自宅 M2 Mac の Vagrant VM OS 選定（Ubuntu のまま / Debian 化）
- `docker-compose.yml` 内のコメントアウト行（学習用残置）は提出前削除
- `docker-compose copy.yml` は提出前削除
- `.env` 1行目の typo（`PADDWORD`→`PASSWORD`、`secerts`→`secrets`）

## 新しいチャット開始時のコピペ用指示文

\`\`\`
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・タスク表・クイズ単独）
- session_logs/0030_session_log_inception.md（本日のSpike: Ubuntu 22.04 で restart policy 不発、Debian移行決定）

今日やること: Debian 12 VM 構築 → タスク 4-7（統合テスト）の T8〜T11 をやり直し

環境: 校舎 iMac + VirtualBox 上に Debian 12 VM を新規構築

セッション開始時刻の記録:
date '+%Y-%m-%d %H:%M'
\`\`\`

## 持ち越し事項（次チャットの AI への引き継ぎ）

**本セッションでは `phase_plan.md` / `inception_progress_snapshot.md` を意図的に更新していない。** 理由と次回の扱いを以下に明記する。

### 未反映の内容
- タスク 4-7 は **継続中**（完了ではない）
- 本セッションの **実動 5.0h** は `inception_progress_snapshot.md` の B4 フェーズ4・タスク 4-7 の「実動」列に **未転記**
- Spike（Ubuntu 22.04 Docker restart 問題、Debian 移行決定）は本ログのみに記録済み

### 理由
Debian 12 VM で T8〜T11 の検証が完了してから、`phase_plan` の「完了済み」と `inception_progress_snapshot` B4 を**一括で更新**したい。現段階で転記すると、次回の進捗ドキュメント更新時に **変更が 2 回に割れて差分が追いにくくなる**ため。

### 次チャット（#0031）でやること（進捗ドキュメント更新）
1. Debian VM で T8〜T11 を実行し合否判定
2. **合格したら**:
   - `phase_plan.md` の「完了済み」に `[x] タスク 4-7` を追記（ドライバー確認のうえ）
   - `inception_progress_snapshot.md` B4 フェーズ4・4-7 の「実動」列に **#0030 の 5.0h と #0031 の実動を合算**して記入
   - B1・B2 の EV/AC/見込み/残りを再計算
3. **不合格なら**: さらに原因調査を継続し、`phase_plan` 更新は先送り

### 横断的タスクとしての扱い（要ドライバー判断）
「Ubuntu → Debian VM 移行」はフェーズ 7（校舎環境移植）と部分的に重複する横断的作業。以下のいずれかで扱う:
- 案 α: **タスク 0-4（仮）「Debian 移行（VM 再構築）」**を新規追加。本番レビュー環境としても Debian を採用する場合
- 案 β: 本件をフェーズ 7 のタスク 7-0 に吸収。校舎環境が別途確定しているなら

次チャット冒頭で AI がこの節を読み、ドライバーに案 α / β のどちらで記録するか確認すること。

---

## 後日訂正（2026-04-22 `#0037`）

本ログの **Spike 1 で報告した「Ubuntu 22.04 で `restart: always` / `unless-stopped` が機能せず」は、`docker kill` API 経由で検証していたための仕様誤解**だったことが `#0037` で判明した。

### 事実関係

- `docker kill <container>`（デフォルト SIGKILL）は **Docker 1.13（2016）以降、restart policy を発動しない**仕様。内部フラグ `HasBeenManuallyStopped=true` が立ち、restart manager がキャンセルする
- 一次資料（moby/moby issue）: [#11065](https://github.com/moby/moby/issues/11065)（2015 起票 → #26464 で 1.13.0 マージ）、[#41302](https://github.com/moby/moby/issues/41302)（2020、現在も open）、[#47792](https://github.com/moby/moby/issues/47792)（2024、現在も open）
- `#0037` で `sudo kill -9 <PID>` 方式（ホスト側からコンテナ PID を直接 kill）で再検証したところ、**Ubuntu 22.04 + VirtualBox + Docker CE 29.1.3 + containerd.io 2.2.3 でも restart が正常発動**（`RestartCount=1, State=running`）することを確認

### 訂正内容

- 本ログ Spike 1 の「**原因の当たり**」（containerd 2.x 系 × Ubuntu 22.04 HWE kernel × VirtualBox 組合せ固有の問題）は **誤推論** として**棄却**
- 3 つの Docker / containerd 組合せ全滅の結果は、**すべて `docker kill` 仕様どおりの挙動**を観測していただけ
- 「Inception での影響・レビュー説明ポイント」節の「現 VM ではこれを満たせないため、Debian VM に移行して検証する」は**不要**。subject L60「crash auto-restart」要件は `kill -9` / OOM / セグフォで restart 発動するため**クリア済み**
- タスク 0-4（Debian 12 VM 移行）の主動機は**消滅**。別動機（`#0031` Vagrant+VBox poweroff 誤検知）も `#0036` タスク 0-9 で Ubuntu 22.04 のまま自動起動成立したため回避済み。0-4 は中止 or 保留判断待ち、0-5（VBoxManage 手動構築）は**中止**（`#0037` 案 a 確定）

### 関連ドキュメント

- [`dev_docs/vm_restart_docker_autostart.md`](../dev_docs/vm_restart_docker_autostart.md) 補足節: `restart: always` の役割と `docker kill` の仕様（全面書換）
- [`session_logs/0036_session_log_inception.md`](./0036_session_log_inception.md) 後日訂正節: PoC 2 の「restart 不発」結論の再評価
- `session_logs/0037_session_log_inception.md` 本件の調査・検証・決定の一次情報