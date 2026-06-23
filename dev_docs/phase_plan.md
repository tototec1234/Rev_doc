# Inception 課題 学習・実装計画 v3

> 更新日: 2026-04-26
> 残り時間: **60時間**（BAC 150h − 完了 EV 90h）

**読み分け:** **ルール・定義・学習論点・完了済みチェックリスト**は本ファイル。**進捗の数値・全フェーズのタスク表（時間・実動・備考）・クイズ単独ログ**は [`dev_docs/inception_progress_snapshot.md`](inception_progress_snapshot.md)（ダッシュボード。**常に最新でなくてよい**。セッション終了時またはドライバー指示で更新。**計画の基準日は本ファイル冒頭の「更新日」を正とし**、スナップショットの記録日とずれていても差異は度外視してよい）。

## 基本方針

- **ベースイメージ**: Alpine 3.22 に統一（penultimate stable version）
  - 根拠: [Alpine Linux公式リリースページ](https://alpinelinux.org/releases/) で最新安定版が 3.23、その一つ前が 3.22
  - 確認コマンド: `docker run --rm alpine:latest cat /etc/alpine-release` → `3.23.4`（2026-04-25 時点）
  - README にリンク＋スクリーンショットを掲載予定
- **Docker secrets**: 必須として実装（compose file secrets を使用予定、Swarm 不要か要確認）
- **開発環境**: M2 Mac + Vagrant (VMware Fusion) → 完成後に校舎環境 (VirtualBox) へ移植
- **Mandatory パートのみ**

### 環境変数・secrets 設計方針（2026-04-11 決定）

#### 背景・根拠

課題書（inspection_subject.pdf Version 5.2）の要件：
- 環境変数の使用は**必須**（line 174）
- `.env` ファイルの使用は**必須**（line 175-176）
- Docker secrets は**強く推奨**（line 176-177）
- Git リポジトリに認証情報があると**失敗**（line 177-179, 249-252）
- ディレクトリ構造例に `secrets/` と `srcs/.env` が両方記載（line 200-214）

#### 方針

| 項目 | 方針 |
|------|------|
| `.env` | 非機密情報のみを記載し、**git 管理する**（`.gitignore` から除外） |
| `secrets/` | パスワード等の機密情報を格納し、**git 管理しない**（`.gitignore` で除外） |
| Docker secrets | compose file secrets を使用（Swarm 不要） |

#### `.env` に記載する変数（非機密情報）

```
YOUR_LEARNER_USERNAME=torinoue
DOMAIN_NAME=${YOUR_LEARNER_USERNAME}.42.fr
MARIADB_DATABASE=wordpress
MARIADB_USER=wpuser
WP_ADMIN_USER=boss42
WP_ADMIN_EMAIL=admin@example.com
WP_USER=wpeditor
WP_USER_EMAIL=editor@example.com
```

- `YOUR_LEARNER_USERNAME`: 課題書の "your learner's username" に対応。`docker-compose.yml` の `device:` パスと `DOMAIN_NAME` で参照
- `${USER}` は使用しない（Vagrant 環境で `vagrant` になるため）

#### `secrets/` に格納するファイル（機密情報）

```
secrets/
├── db_password.txt          # MariaDB ユーザーのパスワード（1行、改行なし）
├── db_root_password.txt     # MariaDB root のパスワード（1行、改行なし）
└── wp_admin_password.txt    # WordPress admin のパスワード（1行、改行なし）
```

#### docker-compose.yml での secrets 定義

```yaml
secrets:
  db_password:
    file: ../secrets/db_password.txt
  db_root_password:
    file: ../secrets/db_root_password.txt
  wp_admin_password:
    file: ../secrets/wp_admin_password.txt

services:
  mariadb:
    secrets:
      - db_password
      - db_root_password
    # ...
```

コンテナ内では `/run/secrets/<name>` として配置され、entrypoint.sh で `cat /run/secrets/db_password` で読み取る。

#### .gitignore

```
secrets/
.vagrant/
.DS_Store
project.zip
```

注: `srcs/.env` は非機密情報のみなので **除外しない**（git 管理する）。

---

## AI協働ルール（AI-Navigated Pair Programming with Scaffolding）

これは42Tokyoの学習課題であり、学習者本人が手を動かすことが必須。
AIはペアプログラミングの **Navigator**（方向を示す人）に徹し、**Driver**（コードを書く人）にならない。

| 用語 | 分野 | この課題での意味 |
|------|------|----------------|
| Scaffolding（足場かけ） | 教育学 | AIがヒント・構造を提供し、学習者が自ら実行する |
| Pair Programming（Navigator/Driver） | アジャイル開発 | Driver=学習者、Navigator=AI |
| Human-in-the-Loop（HITL） | AI運用 | AIが提案し、人間が判断・実行する |

### 実装タスクの進め方

1. **AIが解説・ヒントを出す**（概念、設計方針、確認すべきこと）
2. **AIが確認コマンドを提示** → ユーザーがターミナルで実行し結果を貼る
3. **AIが構造・ヒントを示す** → ユーザーがvim等でコーディング
4. **ユーザーがコードを貼る** → AIがレビュー・フィードバック
5. **根拠はコメントとしてコードに埋め込む**（一次資料URLを含む）

### AIの禁止事項

- ファイルを直接編集・作成しない（運用ドキュメント・セッションログ・`quizzes/` 配下のクイズ MD は除く）
- 完成コードをそのまま提示しない（部分的なヒントやスケルトンは可）
- git操作を実行しない（コマンドの提案のみ）
- ユーザーの代わりにターミナルコマンドを実行しない# ファイル: session_logs/NNNN_session_log_inception.md
# NNNN = 前回ログの番号 + 1（0パディング4桁）
- ユーザーが書いたコードのレビュー
- セッションログ・phase_plan.md の更新（運用ドキュメント）。セッションログで他セッション・`dev_docs`・`quizzes` を指すときは **相対パス付き Markdown リンク**（下記「セッション終了時にAIがやること」内 **セッションログ内の参照表記**）
- **クイズ MD の作成**（`quizzes/` 配下。問題文・選択肢・「自分の回答」・一次資料のみを先に書くフローは下記「クイズ運用ルール」参照）。新規作成時は **作成計画h** を見積もり、[`inception_progress_snapshot.md`](inception_progress_snapshot.md) **B3** に **作成計画h** 列で記入できる
- 一次資料のURL提示
- セッション終了時に、Spike記録・PoC記録の記載対象をユーザーと協議して選定し、セッションログに記録する

### phase_plan.md の更新手順（ドライバー確認付き）

`phase_plan.md` の「完了済み」チェックや日付の更新は、**ドライバー（学習者）が内容を確認・承認したあと**に AI が実行する。

| タイミング | 記録先 | 内容 |
|-----------|--------|------|
| タスク完了をドライバーが宣言したとき | `phase_plan.md` の「完了済み」 | 該当タスクを `[x]` にし、必要なら一行メモを追記 |
| 中間チェックポイントのみのとき | セッションログ（＋任意で下記「進行中」） | 完了チェックは保留。読了範囲・実施コマンド等をログに残す |
| 運用ルールそのものの変更 | `phase_plan.md` 本節 | ドライバーが方針を明示してから AI が追記 |

AI は、ドライバーから「phase_plan をこう更新して」と明示された内容以外を **推測で完了済みにしない**。

### 適用先

- `.cursor/rules/scaffolding-workflow.mdc` に同内容のルールファイルを配置済み
- 新しいチャットでも自動的にAIに適用される

---

## セッション運用ルール

### 1セッションの単位

**基本: 1タスク = 1セッション**（[`inception_progress_snapshot.md`](inception_progress_snapshot.md) B4 のタスク行 1 行に相当）

| タスク時間 | セッション構成 |
|-----------|--------------|
| 1h | 隣接する2〜3タスクをまとめて1セッション可 |
| 2h | 1タスク = 1セッション（基本）|
| 3〜4h | 必ず1タスク = 1セッション |

フェーズ単位の事前クイズ・事後クイズはそれぞれ独立した1セッション。

### 実作業時間の算出（0.5 時間単位で切り上げ）

セッションログの「実作業時間」は、ドライバーが記録した**開始・終了時刻**（`date '+%Y-%m-%d %H:%M'`）から分数を求め、**0.5 時間単位で切り上げ**る（例: 57 分 → **1.0h**、31 分 → **1.0h**、30 分 → **0.5h**）。休憩・中断を除く区間を表に分けて合算してもよい。以降のセッションログでも同じルールを適用する。
セッションログの本文は原則として当該セッション時点の記録とし、誤りの訂正はファイル末尾の ## 後日訂正 に追記する。過去ログの本文を書き換えない（履歴の改ざん防止）
### タスク表の「実動」列（セッションログとの対応）

[`inception_progress_snapshot.md`](inception_progress_snapshot.md) B4 の各タスク行の **「実動」** は、そのタスクに対応する **セッションログに記載した実作業時間**（上記 0.5h 切り上げ後）を転記する。単位は **h**（例: `2.0h`、`5.0h`）。未着手・未記録は **`-`**。

**1 セッションで隣接タスクのみをまとめた場合（例: タスク n-m と n-m+1）** で、**合計の実作業時間しかログに無い**ときは、**番号が若い行（n-m）に合計を書き**、**続く行（n-m+1）は `-`** とする（内訳が後から分かったら行ごとに修正してよい）。

**1 セッションに事前クイズとタスクが混在**するなど、タスク表の行と 1:1 で対応しない場合は、該当行は `-` とし、**備考にセッションログ番号**を書く。

セッション終了時（タスク完了のたび）、ドライバー確認のうえ **本列を更新**する（主にスナップショット B4）。AI がセッションログ作成時に更新してよいのは、ドライバーがその内容を承認した場合に限る（既存の「phase_plan.md の更新手順」に準拠）。

### クイズ単独セッションの実作業時間（一覧表）

**→ [`inception_progress_snapshot.md`](inception_progress_snapshot.md)** に移動した（表・集計・運用はそちらを編集する）。

### セッション開始時（AIへの指示文テンプレート）

新しいチャットの冒頭に以下をコピペする:

```
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・**全フェーズのタスク表**・クイズ単独ログ。任意）
- session_logs/ 内の最新セッションログ（最も番号が大きいファイル）

今日やること: [タスク番号とタスク名] 例: タスク1-4（MariaDB Dockerfile 作成）

セッション開始時刻の記録（ターミナルで実行し、結果をチャットに貼る）:
date '+%Y-%m-%d %H:%M'
```

**`phase_plan` 本節とセッションログの関係:** 上記は**汎用**の雛形。各セッションの終了時、当該 `session_logs/NNNN_session_log_inception.md` 末尾（または専用節）に **「## 新しいチャット開始時のコピペ用指示文」** として、**埋めた版**（読むべきファイルに**そのセッションのログ**を含める、`今日やること`、環境メモ等）を置き、**次の AI チャットへの引き継ぎ**に使う。過去ログ例: `session_logs/0030_session_log_inception.md` 該当節。次チャット冒頭では原則 **番号が最大のセッションログに付いたコピペ**を優先する（本節の汎用テンプレと同じ役割）。

### セッション終了時にAIがやること（必須）

1. **ドライバーの確認のうえ**、完了したタスクを `phase_plan.md` の「完了済み」に追記（中間進捗のみのセッションではセッションログに記録し、完了チェックは保留可。手順は上記「phase_plan.md の更新手順」参照）。あわせて、[`inception_progress_snapshot.md`](inception_progress_snapshot.md) B4 の該当タスク行の **「実動」** にセッションログの実作業時間を転記する（`phase_plan` にタスク表を二重に持たない運用。運用は上記「タスク表の『実動』列」参照）。
2. **クイズ単独セッション**の場合は、[`inception_progress_snapshot.md`](inception_progress_snapshot.md) の **B3** に **1 行追加**し、**実動** を記入する（タスク完了チェックは不要なことが多い）。
3. **進捗・クイズ単独**（[`inception_progress_snapshot.md`](inception_progress_snapshot.md)）の **更新日**・表を、セッションログと突き合わせて再計算・更新する（ドライバー確認のうえ）。**さらにファイルを分割するか**はドライバーに確認すること。
4. 次のセッションログを作成してコミット:

```bash
# ファイル: session_logs/NNNN_session_log_inception.md
# NNNN = 前回ログの番号 + 1（0パディング4桁）
```

セッションログの構成:

```markdown
# セッションログ #NNNN

> 日付: YYYY-MM-DD
> セッション種別: [事前クイズ / タスクX-Y / 事後クイズ / 統合テスト 等]
> 対応フェーズ: X
> 開始: YYYY-MM-DD HH:MM（AIが `date` コマンドで取得）
> 終了: YYYY-MM-DD HH:MM（AIが `date` コマンドで取得）
> 実作業時間: X.Xh（ユーザー自己申告）
> 計画時間: Xh（`inception_progress_snapshot.md` B4 の該当タスクから転記）

## このセッションで完了したこと
（箇条書き）

## Spike記録
（技術的な不確実性を解消するための調査・実験の記録）
（記載対象が多数の場合、セッション終了時にAIと協議して選定する）
（各Spikeは以下の構成で記載する:）
- **Spikeタイトル**
- コマンド（実行したコマンド全文）
- 結果（実行結果）
- 解説（なぜこうなるか、Inception での影響、レビューでの説明ポイント）

## PoC記録
（「この方法で動くか？」を最小限のコードで検証した記録）
（記載対象が多数の場合、セッション終了時にAIと協議して選定する）
（各PoCは以下の構成で記載する:）
- **PoCタイトル**
- 目的（何の実現可能性を検証するか）
- 手順（実行したコマンドや操作）
- 結果（実行結果）
- 判定（成功 / 失敗 + 理由）

## 現在のファイル状態
（変更・作成したファイルのみ記載）

## 次のセッションでやること
（タスク番号と名前、必要なら注意事項）
- セッション開始時: `date '+%Y-%m-%d %H:%M'` を実行して開始時刻を記録（上記「開始」欄やチャットへの貼り付けに用いる）

## 未解決事項
（あれば）

## 一次資料（任意）
他セッション・`../dev_docs/`・`quizzes/` を指す場合は**相対パスの Markdown リンク**（下記「セッションログ内の参照表記」）。

## 新しいチャット開始時のコピペ用指示文
（上記テンプレートに今日やることを埋めたもの）
```

**セッションログ内の参照表記（以降この運用に統一）:** 他セッション（例: `0030_session_log_inception.md`）・`../dev_docs/`・`quizzes/` 等への言及は、**`[表示名](相対パス)`** を使う。`session_logs/NNNN_...md` 同士は `[#0030](0030_session_log_inception.md)`。`dev_docs` はログからは `[vm_restart…](../dev_docs/vm_restart_docker_autostart.md)`。`phase_plan.md`（`dev_docs` 在住）本文から他ファイルを指すときは、例: セッションログへ [`0038`](../session_logs/0038_session_log_inception.md)。**バッククォートだけの裸パス**に頼らない。Spike 参照・一次資料で特に有効。実装例: [`0038` の一次資料・Spike 節](../session_logs/0038_session_log_inception.md)。

AIの動作:
- セッション開始時: `date '+%Y-%m-%d %H:%M'` を実行して開始時刻を記録
- セッション終了時: 同コマンドで終了時刻を取得、ユーザーに実作業時間を確認して記録

4. git commit（**提案のみ。実行はユーザーの明示的な指示があるまで行わない**）:
```bash
git add .
git commit -m "タスクX-Y: [完了内容の一言説明]"
```

---

## クイズ運用ルール

各フェーズおよび主要タスクに対して、以下のクイズを実施する。

### 保存先

`quizzes/` ディレクトリ（プロジェクトルート直下）

### ファイル命名規則

```
XXYY_<topic>_<pre|post>_quiz_inception.md
```

- `XX`: フェーズ番号（0パディング2桁）
- `YY`: タスク番号（0パディング2桁、フェーズ単位のクイズは `00`）
- `<topic>`: トピック名（スネークケース）
- `<pre|post>`: 事前 or 事後

**例:**
- フェーズ1の事前クイズ → `0100_alpine_mariadb_pre_quiz_inception.md`
- タスク1-4の事後ミニクイズ → `0104_mariadb_dockerfile_post_quiz_inception.md`
- フェーズ3の事後クイズ → `0300_wordpress_alpine_post_quiz_inception.md`

**理由:** `cat` で補完する際にテンキーだけで番号選択でき、常に昇順に並ぶ。

| 種類 | タイミング | 目的 | 保存先 |
|------|-----------|------|--------|
| **事前クイズ (pre)** | フェーズ/タスク開始前 | 現時点の理解度を測定。何がわかっていないかを自覚する | `quizzes/XXYY_<topic>_pre_quiz_inception.md` |
| **事後クイズ (post)** | フェーズ/タスク完了後 | 定着度を確認。弱点を洗い出す | `quizzes/XXYY_<topic>_post_quiz_inception.md` |

### クイズMDの各Q構成（pre/post共通）

各Qは以下の構成とする。**見出しは短いタイトル、直下に質問文の全文を記載**すること。
後から見直したときに質問内容が一目でわかるようにするため。

```
## Q1. 短いタイトル

質問文の全文をここに記載する。選択肢がある場合はリストで列挙する。

**自分の回答：**
（ここに自分の回答）

**正解：**
（正解の内容）

**解説：**
（解説）

**一次資料：**
- [リンクテキスト](URL)
```

### クイズMD作成フロー（AI と ドライバーの役割分担）

AIが先に正解・解説を書くと、ドライバーの視界に答えが入り自分で考える機会を奪う。そのため以下のフローで進める。

| ステップ | 誰が | やること |
|---------|------|---------|
| 1. MD 作成 | **AI** | 問題文・選択肢・「自分の回答：（ここに記入）」・一次資料 のみを書いた MD を作成。**正解・解説は書かない** |
| 2. 解答 | **ドライバー** | 「自分の回答」欄を埋める |
| 3. 提出 | **ドライバー** | 埋めた MD をチャットに貼る |
| 4. 採点 | **AI** | 正解・解説を各Qに追記し、MD を更新する |

### postクイズ結果MDの構成

```
# Inception レビュー対策ノート - ○○編

## Q1〜Qn: 問題・自分の回答・正解・解説（質問文の全文を必ず含める）

## 今日詰まったポイント（実装メモ）

## レビュー想定問答集（弱点中心）
  ← postクイズで間違えた/曖昧だった箇所を重点的に
```

---

## 現状分析（進捗の数値）

**定義・全体サマリ・フェーズ別表・クイズ単独ログ**は **[`inception_progress_snapshot.md`](inception_progress_snapshot.md)** に切り出した（数値の一次情報はセッションログ。再計算の手順は同ファイルの「運用」参照）。

### 完了済み
- [x] Vagrant + VMware Fusion 環境構築（Vagrantfile, init.sh）
- [x] MariaDB コンテナ（Dockerfile + init.sh）基本動作確認済み（Debian bookworm）
- [x] WordPress コンテナ（Dockerfile + init.sh）着手
- [x] WordPress 事前クイズ実施済み → `quizzes/0000_wordpress_pre_quiz_inception.md`（v1計画以前に実施）
- [x] MariaDB 事後クイズ実施済み → `quizzes/0000_mariadb_post_quiz_inception.md`（v1計画以前に実施）
- [x] フェーズ1 事前クイズ実施済み → `quizzes/0100_alpine_mariadb_pre_quiz_inception.md`
- [x] タスク 1-1: Alpine 3.21 の M2 Mac + Vagrant 動作検証 → **OK**（aarch64, apk, mariadbd 11.4.8 全て動作確認）
- [x] タスク 1-2:  MariaDB 精読 → 事後クイズ `quizzes/0102_mariadb_reference_post_quiz_inception.md`
- [x] タスク 1-3: 一次資料の読み込み（mariadb-install-db 公式ドキュメント + Alpine Wiki MariaDB）
- [x] AI協働ワークフロー定義（横断的施策）: AI-Navigated Pair Programming with Scaffolding 方式の策定、`.cursor/rules/scaffolding-workflow.mdc`（Policy as Code）+ `phase_plan.md`（運用ドキュメント）に成文化
- [x] タスク 1-4: MariaDB Dockerfile を Alpine 3.21 で新規作成 → ビルド成功、イメージ内部検証完了
- [x] タスク 1-5: `zaphod-mariadb.cnf` 作成 → `bind-address = 0.0.0.0`、`skip-networking = 0` で TCP 有効化、アルファベット順制御
- [x] タスク 1-6: `entrypoint.sh` 本実装完成 → 初期化ガード + ping ループ（42回タイムアウト）+ `exec mariadbd`
- [x] タスク 1-7: MariaDB 単体テスト → 5段階初期化フロー確認、DB・ユーザー作成確認、全項目合格
- [x] フェーズ1 事後クイズ → `quizzes/0100_alpine_mariadb_post_quiz_inception.md`（全18問、弱点の洗い出し完了）
- [x] フェーズ2 事前クイズ → `quizzes/0200_nginx_pre_quiz_inception.md`（全18問、弱点の洗い出し完了）
- [x] タスク 2-1: NGINX + TLS の概念学習 → 一次資料（Beginner’s Guide / `ngx_http_ssl_module` / RFC 8446 ほか）読了、`ngx_http_fastcgi_module` 確認、リバースプロキシ／**上流（upstream）** の整理 → `dev_docs/nginx_reverse_proxy_upstream_memo.md`
- [x] タスク 2-2:  NGINX 精読（参考実装の Dockerfile + `nginx.conf`）→ 実装と横断して消化
- [x] タスク 2-3: NGINX 用 Dockerfile 作成 → Alpine 3.21、`openssl`、自己署名証明書、`ENTRYPOINT` と `daemon off` 等 → `srcs/requirements/nginx/Dockerfile`
- [x] タスク 2-4: `nginx.conf` 作成 → TLS、443、`fastcgi_pass`、静的配信 → `srcs/requirements/nginx/conf/torinoue_nginx.conf`（学習メモ: `dev_docs/inception_nginx_daemon_memo.md`, `dev_docs/docker_nginx_study.md`）。**タスク 2-4 専用の事後ミニクイズは実施しない**（`0200_nginx_pre_quiz_inception.md` で `ssl_protocols` / `try_files` / `fastcgi_pass` のサービス名解決などを既にカバーしたため、計画から除外）
- [x] タスク 2-5: NGINX 単体テスト（TLS・443）→ ユーザ定義ネットワーク + コンテナ名 `wordpress` スタブ（方針 A）、`curl -v` で TLSv1.3 確認 → `session_logs/0010_session_log_inception.md`
- [x] タスク 2-6: NGINX + MariaDB 接続テスト（静的ページ）→ `inception-test-net` 上で NGINX・MariaDB・`wordpress` スタブを配置、`index.html` を手動配置して `curl` で HTTP 200、MariaDB は `mariadb-admin ping` で確認 → `nginx.conf` 変更なし → `session_logs/0011_session_log_inception.md`
- [x] フェーズ2 事後クイズ → `quizzes/0200_nginx_post_quiz_inception.md`（全13問、選択式7/7 全問正解、弱点: Q11 設計レベルの説明力・Q7 `docker network connect` の正確な理解）
- [x] タスク 0-1: 機密情報の扱いと secrets ディレクトリの構成の検討 → 環境変数・secrets 設計方針を「基本方針」セクションに追記、`YOUR_LEARNER_USERNAME` 変数の採用決定
- [x] タスク 0-2: 進捗管理・ダッシュボード整備（`phase_plan` / `inception_progress_snapshot.md` の再構成・タスク表集約）→ **着手** 2026-04-12 23:08（`0022` 直後）／**実動 3.0h**／`session_logs/0023_session_log_inception.md`
- [x] タスク 3-1:  WordPress 精読 → Dockerfile（Alpine 3.21, PHP拡張8個, wp-cli）, entrypoint.sh（MariaDB待機タイムアウト付き, wp-config生成, コアDL, 2ユーザー作成）, www.conf（PHP-FPM設定, デフォルト値採用）作成完了。重要な設計判断: `wp core download` のタイミングを Dockerfile から entrypoint.sh に変更（bind mount 対応）
- [x] タスク 3-2: WordPress Dockerfile 詳細検証 → `dev_docs/0409php_packages.md` に基づく最小 `apk` 構成、`COPY`/wp-cli 手順整理、`docker run --entrypoint php83 … -m` でモジュール確認。課題書に拡張個数の義務は無く、計画の「13個」は誤記のため撤廃方針を確認
- [x] タスク 3-3: `www.conf` 作成完了（`listen = 9000`、Alpine デフォルト `pm.*` 採用）— 3-1 で初版作成、本セッションでレビュー・完了宣言
- [x] タスク 3-4: `entrypoint.sh` 本実装（MariaDB 待機・`wp-config`・コア DL・2 ユーザー作成）→ 事後ミニクイズ `quizzes/0304_wordpress_entrypoint_post_quiz_inception.md`／**完了宣言・内容確認** `session_logs/0019_session_log_inception.md`
- [x] タスク 3-5: MariaDB + WordPress 2 コンテナテスト → `inception-test-net` 上で結線、`mariadb-client`・`memory_limit`・entrypoint 順（core DL → `wp config create`）を整理、`wp db check` で全テーブル OK → `session_logs/0020_session_log_inception.md`
- [x] タスク 3-6: 3コンテナ統合テスト（NGINX追加）→ ユーザ定義ネットワーク `test-net`、`docker run` で 3 サービス、NGINX `-p 443:443`、Vagrant `443→443` + Mac の `/etc/hosts` で **`https://torinoue.42.fr/`** をブラウザ確認 → `session_logs/0021_session_log_inception.md`
- [x] タスク 4-1: 一次資料読み込み（**実動 5.0h**）→ [Compose file secrets](https://docs.docker.com/compose/how-tos/use-secrets/)、[healthcheck](https://docs.docker.com/reference/compose-file/services/#healthcheck)、[volumes](https://docs.docker.com/reference/compose-file/volumes/) をすべて目を通した。**healthcheck は課題に明示がないため提出物・計画から除外**する判断（根拠: `dev_docs/subject_ja.md` クラッシュ時再起動は `restart` で満たせる旨）。補助資料として Qiita（etaroid 氏）3 件を参照。→ `session_logs/0022_session_log_inception.md`
- [x] タスク 4-2: `docker-compose.yml` 完成（**実動 2.0h**）→ 3サービス・`container_name`・`networks`(bridge)・`volumes`(`driver_opts`)・`restart: unless-stopped`・`depends_on`・`env_file`・NGINX に `wordpress_data` ボリューム追加。`environment:` の重複削除、`dns: 8.8.8.8` 除去。校舎 VirtualBox 環境で動作確認済み。→ `session_logs/0026_session_log_inception.md`
- [x] タスク 4-3: secrets ディレクトリ＋ファイル作成（**実動 1.0h**）→ `secrets/db_password.txt`, `db_root_password.txt`, `wp_admin_password.txt`（改行なし）。`.gitignore` で除外済み確認。→ `session_logs/0027_session_log_inception.md`
- [x] タスク 4-4: docker-compose.yml に secrets 定義追加（**実動 1.5h**）→ トップレベル `secrets:` 3 つ + mariadb/wordpress サービスへの配布。`.env` パスワード 3 行コメントアウト（4-6 先行）。502 確認（entrypoint 未対応のため想定通り）。→ `session_logs/0028_session_log_inception.md`
- [x] タスク 4-5: 各 entrypoint.sh を secrets 読み取り対応に修正（**実動 1.5h**）→ MariaDB: if ブロック内で `db_password` 読み取り、WordPress: 冒頭で `db_password` + if ブロック内で `wp_admin_password` / `wp_editor_password` 読み取り。`--build` なしで segfault する問題を解決。→ `session_logs/0029_session_log_inception.md`
- [x] タスク 4-6: .env をパスワード類排除、非機密値のみに整理（**実動: 4-5 に含む**）→ `WP_USER_PASSWORD` も `wp_editor_password` として secrets に移行。コメントアウト行削除。→ `session_logs/0029_session_log_inception.md`
- [x] タスク 4-7: 統合テスト（**本セッション実動 1.0h** ＋ 事前 Spike 0.5h `#0035` → 4-7 実動計 **1.5h** 扱い）→ T1〜T7 合格は `#0030`。**T8〜T11 やり直し**（`#0037` のとおり T10 は `sudo kill -9 <PID>`、`docker kill` は不適）・T10/T11 含め合格。`session_logs/0038_session_log_inception.md`
- [x] タスク 5-1: Makefile 作成（**実動 2.5h**）→ ルート `Makefile` に `all`/`build`/`up`/`up-no-build`/`down`/`down-v`/`re`、`docker compose -f ./srcs/docker-compose.yml` の変数化、補助ターゲット `curl-https`・`inspect*`。dry-run・`make up`/`down`/`down-v` 実動確認。→ `session_logs/0039_session_log_inception.md`
- [x] タスク 0-6: VM再起動時のDocker自動起動設定（**実動 2.0h**）→ 共有フォルダマウント完了待機スクリプト `/usr/local/bin/inception-start.sh` + systemd サービス `/etc/systemd/system/inception.service` で実装。Vagrant + VMware Fusion 環境で検証成功。→ `dev_docs/vm_restart_docker_autostart.md`、`session_logs/0032_session_log_inception.md`
- [x] タスク 0-7: Docker イメージの `latest` タグ排除・Dockerfile build 検証（**実動 0.5h**）→ `srcs/docker-compose.yml` の 3 サービスに `image: <service>:42` を追記。`docker image inspect --format '{{.RepoDigests}}'` で pull/build を判定し、`srcs-*` はすべてローカル build であることを確認。42 評価シート「No `latest` tag. Container names must be the same as their service name.」要件対応。校舎 iMac + VirtualBox 環境で検証。→ `session_logs/0033_session_log_inception.md`
- [x] タスク 0-8: 進捗管理方式の見直し（BAC 定義確定・Phase 9 新設）（**実動 1.0h**）→ BAC を「全フェーズのタスク表『時間』列の純合計のみ」に一本化。クイズを Phase 9 のタスクとして可視化（9-0〜9-8）。「見込み時間」「残り」「クイズ単独 BAC」を廃止。`inception_progress_snapshot.md` の B1 単一列化・B2 全行再計算・B4 Phase 9 新設・C 節改訂、`phase_plan.md` のフェーズ一覧改訂・Phase 9 セクション新設。→ `session_logs/0034_session_log_inception.md`
- [x] タスク 0-10: `docker kill` 仕様再調査・restart 問題終結（**実動 1.0h**）→ `#0030` / `#0036` での「restart 不発」は `docker kill` が Docker 1.13（2016）〜で `HasBeenManuallyStopped` を立てる仕様による誤認と確定（moby/moby #11065 / #26464 / #41302 / #47792）。`sudo kill -9 <PID>` で restart 正常発動を確認し、subject L60 要件クリア・4-7 T10 ブロック解除。`dev_docs/vm_restart_docker_autostart.md` 補足節を全面書換（ドライバー）、旧版を `dev_docs/archive/vm_restart_docker_autostart_old.md` に退避。`inception_progress_snapshot.md` 更新、`#0030` / `#0036` に後日訂正節追記。→ `session_logs/0037_session_log_inception.md`
- [x] タスク 8-3: ライブ修正練習（レビュー実演環境準備、**実動 5.0h**）→ 2VM 分離（server/client）、NAT Network 疎通、`torinoue.42.fr` 名前解決、`srcs/vm/Makefile` の VBoxManage 運用ターゲット整備。3台目VM（ライブコーディング用クライアント）拡張手順を `dev_docs/vm_review_setup_runbook.md` に整理。→ `session_logs/0040_session_log_inception.md`
- [x] タスク 0-11: 校舎VM Vogsphere SSH 接続準備（**実動 1.0h**）→ 校舎 iMac の VirtualBox VM（`inception-server`）内で ed25519 鍵生成、42 intra に公開鍵登録、`git clone git@vogsphere-v2.42tokyo.jp:vogsphere/<repo>` 成功（740 objects / 2.95 MiB）。秘密鍵は VM 外へ持ち出さない方針確定。→ `session_logs/0041_session_log_inception.md`
- [x] タスク 0-13: M2 Mac + VMware Fusion 環境構成修正・疎通確認（**実動 3.0h**）→ Docker repo URL 修正（debian→ubuntu）、Docker DNS 問題解決（daemon.json）、volume bind path typo 修正、init.sh 恒久修正。`vagrant destroy -f && vagrant up --provision` 一発動作を確認。→ `session_logs/0043_session_log_inception.md`

### 発見された重大な問題（レビュー結果）
1. ~~管理者ユーザー名違反: `wpadmin` → "admin" を含む~~ → `boss42` に修正済み
2. ~~WordPress Dockerfile URL typo~~ → 修正済み
3. ~~docker-compose.yml: networks なし、volume driver_opts なし、restart なし（課題要件違反）~~ → タスク 4-2 で解消（networks/volumes/restart/container_name 等すべて設定済み）
4. ~~NGINX 未実装~~ → Dockerfile・`nginx.conf` は実装済み、**タスク 2-5・2-6（TLS 単体テスト、NGINX + MariaDB 共存での静的 HTML 配信）完了**（compose 統合は未）
5. secrets 未設定
6. ~~ベースイメージ: Debian bookworm → Alpine 3.21 へ全面変更が必要~~ → **Alpine 3.22 で全コンテナ統一済み（2026-04-25 確定）**
7. WordPress Dockerfile: PHPモジュール ~~拡張が不足~~ 最小構成で 3-2 完了 必要なモジュールは後にテストして見極める
8. MariaDB init.sh: `--skip-password` は MariaDB では機能しない可能性
9. WordPress init.sh: MariaDB 待機ロジックがない（致命的）
10. php-fpm バージョン番号ハードコード（Alpine 化で壊れる）

---

## フェーズ一覧（BAC 149h）

| # | フェーズ | 時間 | クイズ |
|---|---------|------|--------|
| 0 | 横断的タスク（Cross-cutting） | 28h | - |
| 1 | Alpine 3.21 基盤構築 + MariaDB 書き直し | 13h | （→フェーズ 9-1）|
| 2 | NGINX コンテナ構築 | 14h | （→フェーズ 9-2）|
| 3 | WordPress コンテナ再構築 | 12h | （→フェーズ 9-3）|
| 4 | Docker Compose 統合 + secrets | 14h | （→フェーズ 9-4。healthcheck は課題非明示のため計画から除外・タスク 4-1 判断）|
| 5 | Makefile + テスト | 7h | （→フェーズ 9-5）|
| 6 | ドキュメント作成 | 11h | （→フェーズ 9-6）|
| 7 | 校舎環境移植 | 9h | （→フェーズ 9-7）|
| 8 | レビュー準備 | 11h | （→フェーズ 9-8）|
| 9 | クイズ実施（2026-04-21 新設）| 32h | 9-0〜9-8（プレフィックス `XX00_` 単位でタスク化）|
| **合計** | | **150h** | |

※ **合計の算出**: 生値合計 27.5+13+14+12+14+7+11+9+11+31.5 = **150h**。フェーズ 0（28h）と 9（32h）は各行で 0.5h 切上げ表記のため、**行和は 151h** となるが BAC の正は生値合計 **150h**（`inception_progress_snapshot.md` B1 参照）。

※ **フェーズ 9 新設の意図**: BAC 定義を「タスク表の時間列のみ」に確定したため、クイズの計画・実動を可視化するためにフェーズ 9 としてタスク化。詳細は [`inception_progress_snapshot.md` B4 フェーズ 9](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)。

---

## フェーズ 0: 横断的タスク（Cross-cutting）

計画外に発生した設計検討、方針決定、環境問題の解決など、特定フェーズに属さない横断的タスクを記録する。

**タスク一覧（時間・実動・実施日・備考）・BAC:** [`inception_progress_snapshot.md`](inception_progress_snapshot.md)（冒頭の **A'** 進行中抜粋・**B1/B2** 数値・**B4** フェーズ 0 タスク表）。

### 横断的タスク発生時の運用ルール

1. 横断的タスクは「フェーズ 0」に追加する（0-1, 0-2, ... と番号を振る）
2. 既存フェーズのタスク番号は変更しない（過去のセッションログとの整合性を維持）
3. 横断的タスクのセッションログには、「次のセッションでやること」に**元のフェーズの継続タスク**を記載する
4. 「最新のセッションログを読め」というルールはそのまま維持する

---

## フェーズ 1: Alpine 3.21 基盤構築 + MariaDB 書き直し（14時間）

### 事前クイズ → `quizzes/0100_alpine_mariadb_pre_quiz_inception.md`
- Alpine と Debian の違い（パッケージマネージャ、シェル、ユーザー管理）
- `apk` の基本コマンド
- Alpine の `ash` と `bash` の違い
- MariaDB の `mariadb` コマンドと MySQL の `mysql` コマンドの違い
- PID 1 の意味と `exec` の役割
- `CMD` vs `ENTRYPOINT` の違い

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 1](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

**タスク 1-2 の事後ミニクイズ → `quizzes/0102_mariadb_reference_post_quiz_inception.md`**
- `mariadb-install-db` の役割とビルド時実行の問題点
- 一時起動 → シャットダウン → 本番起動の理由
- `sleep` 固定待機の問題点と改善方法
- `IF NOT EXISTS` と冪等性
- `apk add --no-cache` の意味

**タスク 1-4 の事後ミニクイズ → `quizzes/0104_mariadb_dockerfile_post_quiz_inception.md`**
- `mariadbd` と `mysqld` の違い
- Alpine で MariaDB をインストールするパッケージ名
- `ENTRYPOINT` と `CMD` の使い分け

**タスク 1-6 の事後ミニクイズ → `quizzes/0106_mariadb_entrypoint_post_quiz_inception.md`**
- `--skip-networking` の意味
- 初期化ガード `if [ ! -d "/var/lib/mysql/mysql" ]` の仕組み
- `exec` を使わないとどうなるか
- ソケット vs TCP 接続の違い

### 事後クイズ → `quizzes/0100_alpine_mariadb_post_quiz_inception.md`
- 上記ミニクイズの弱点を中心に
- レビュー想定問答集付き

---

## フェーズ 2: NGINX コンテナ構築（14時間）

### 事前クイズ → `quizzes/0200_nginx_pre_quiz_inception.md`
- TLS とは何か、SSL との違い
- TLSv1.2 と TLSv1.3 の違い
- 自己署名証明書とは何か
- リバースプロキシとは何か
- `fastcgi_pass` とは何か
- NGINX の設定ファイル構造（events, http, server, location）

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 2](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

### 事後クイズ → `quizzes/0200_nginx_post_quiz_inception.md`
- レビュー想定問答集付き

---

## フェーズ 3: WordPress コンテナ再構築（12時間）

### 事前クイズ → `quizzes/0300_wordpress_alpine_pre_quiz_inception.md`
- PHP-FPM とは何か、なぜ NGINX が直接 PHP を実行できないのか
- `www.conf` の `listen = 9000` の意味
- wp-cli の主要コマンド（core download, config create, core install, user create）
- Alpine での PHP パッケージ名の違い（php83 等）
- `--allow-root` を使うべきか否か

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 3](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

**タスク 3-4 の事後ミニクイズ → `quizzes/0304_wordpress_entrypoint_post_quiz_inception.md`**
- MariaDB 待機ループの仕組みとタイムアウトの必要性
- `wp core install` と `wp core download` の違い
- 管理者ユーザー名に "admin" を含んではならない理由

### 事後クイズ → `quizzes/0300_wordpress_alpine_post_quiz_inception.md`
- レビュー想定問答集付き

---

## フェーズ 4: Docker Compose 統合 + secrets（14時間）

**メモ（2026-04-12 タスク 4-1）:** 課題書に **healthcheck の明示なし**。`depends_on` の起動順と **entrypoint 側の待機**で足りる方針。提出物の `docker-compose.yml` に **healthcheck は含めない**。一次資料の healthcheck 範囲は**読了のみ**。

### 事前クイズ → `quizzes/0400_compose_secrets_pre_quiz_inception.md`
- Docker named volume と bind mount の違い
- `driver_opts` の `type: none, device: ..., o: bind` の意味
- Docker secrets（compose file secrets）の仕組み
- `healthcheck` の構文と `depends_on: condition:`（**理解用**。提出物には healthcheck を書かない方針）
- Docker network（bridge）の仕組み
- `restart: always` の動作

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 4](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)（**進行中の抜粋**は同ファイル冒頭 **A'**）

**タスク 4-2 の事後ミニクイズ → `quizzes/0402_compose_yml_post_quiz_inception.md`**
- `network: host` や `--link` が禁止されている理由
- named volume の `driver_opts` で bind しているのに bind mount ではない理由
- `depends_on` の保証範囲（起動順）と、アプリ側待機が必要な理由（healthcheck を使わない前提でも説明できること）

**タスク 4-4 の事後ミニクイズ → `quizzes/0404_compose_secrets_post_quiz_inception.md`**
- compose file secrets と Docker Swarm secrets の違い
- secrets が `/run/secrets/` に配置される仕組み
- .env と secrets の使い分け基準

### 事後クイズ → `quizzes/0400_compose_secrets_post_quiz_inception.md`
- レビュー想定問答集付き

---

## フェーズ 5: Makefile + テスト（7時間）

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 5](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

### 事後クイズ → `quizzes/0500_makefile_test_post_quiz_inception.md`
- `tail -f`, `sleep infinity`, `while true` が禁止される理由
- PID 1 のベストプラクティス
- `latest` タグが禁止される理由
- コンテナ再起動のテスト方法
- レビュー想定問答集付き

---

## フェーズ 6: ドキュメント作成（11時間）

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 6](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

### 事後クイズ → `quizzes/0600_docs_post_quiz_inception.md`
- VM vs Docker: カーネル共有の有無、隔離の仕組み（namespaces/cgroups）、Inception で両方使う理由
- Secrets vs Env: `docker inspect` での可視性、`/run/secrets/` マウントの仕組み、課題要件での使い分け
- Docker Network vs Host: bridge ネットワークの隔離性、ポート公開の違い、Inception での設計意図
- Volumes vs Bind Mounts: Docker 管理 vs ホストパス依存、ライフサイクルの違い、永続化の設計判断
- レビュー想定問答集付き

---

## フェーズ 7: 校舎環境移植（9時間）

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 7](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

### 事後クイズ → `quizzes/0700_migration_post_quiz_inception.md`
- VMware Fusion と VirtualBox の違い
- bento/ubuntu-22.04 と arm64 版の違い
- 校舎環境での制約事項
- レビュー想定問答集付き

---

## フェーズ 8: レビュー準備（11時間）

**タスク一覧（時間・実動・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 8](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

### 総合クイズ → `quizzes/0800_final_review_quiz_inception.md`
全フェーズ横断。以下のカテゴリを網羅:
- Docker 基礎（PID 1, ベースイメージ, Dockerfile ベストプラクティス）
- Docker Compose（networks, volumes, secrets, restart、healthcheck は任意理解）
- MariaDB（初期化フロー, 冪等性, ソケット vs TCP）
- NGINX（TLS, リバースプロキシ, fastcgi）
- WordPress（PHP-FPM, wp-cli, ユーザー管理）
- インフラ全体（通信フロー, セキュリティ, 永続化）

---

## フェーズ 9: クイズ実施（32時間 / 2026-04-21 新設）

**タスク一覧（時間・実動・実施日・備考）・BAC:** [`inception_progress_snapshot.md`・B4・フェーズ 9](inception_progress_snapshot.md#b4-フェーズ別タスク詳細全フェーズ)

**意図:** BAC 定義を「タスク表の時間列のみ」に確定したことに伴い、クイズの計画・実動をタスクとして可視化するために新設。各タスクはクイズ MD ファイル名プレフィックス（`0000_`〜`0800_`）と対応。

**タスク番号と対応クイズ群:**
- 9-0: `0000_` v1 計画以前のクイズ（履歴のみ、BAC 計上なし）
- 9-1: `0100_` フェーズ 1 関連クイズ（pre + post）
- 9-2: `0200_` フェーズ 2 関連（pre + post）
- 9-3: `0300_` フェーズ 3 関連（pre + post）
- 9-4: `0400_` フェーズ 4 関連（pre + post）
- 9-5: `0500_` フェーズ 5 関連（post のみ）
- 9-6: `0600_` フェーズ 6 関連（post のみ）
- 9-7: `0700_` フェーズ 7 関連（post のみ）
- 9-8: `0800_` 総合クイズ

**集計ルール:** フェーズ単位クイズ（`XX00_pre/post`）と総合クイズ（`0800_final`）の **実施計画h のみ** を BAC に含める。作成計画h は除外（B3 に参考値として保持）。ミニクイズ（`01XX_` で YY≠00、例: `0102_`・`0402_`）は元フェーズの該当 task セッション内で実施する運用のため Phase 9 BAC に含めない。

---

## クイズ成果物一覧

すべて `quizzes/` ディレクトリに保存。

### 既存（v1計画以前に実施、移行済み）

| ファイル名 | 内容 |
|-----------|------|
| `0000_wordpress_pre_quiz_inception.md` | WordPress 事前クイズ（Debian 時代） |
| `0000_mariadb_post_quiz_inception.md` | MariaDB 事後クイズ（Debian 時代） |

### フェーズ単位

| ファイル名 | フェーズ | 種類 |
|-----------|---------|------|
| `0100_alpine_mariadb_pre_quiz_inception.md` | 1 | pre |
| `0100_alpine_mariadb_post_quiz_inception.md` | 1 | post |
| `0200_nginx_pre_quiz_inception.md` | 2 | pre |
| `0200_nginx_post_quiz_inception.md` | 2 | post |
| `0300_wordpress_alpine_pre_quiz_inception.md` | 3 | pre |
| `0300_wordpress_alpine_post_quiz_inception.md` | 3 | post |
| `0400_compose_secrets_pre_quiz_inception.md` | 4 | pre |
| `0400_compose_secrets_post_quiz_inception.md` | 4 | post |
| `0500_makefile_test_post_quiz_inception.md` | 5 | post |
| `0600_docs_post_quiz_inception.md` | 6 | post |
| `0700_migration_post_quiz_inception.md` | 7 | post |
| `0800_final_review_quiz_inception.md` | 8 | 総合 |

### タスク単位（事後ミニクイズ）

| ファイル名 | タスク | 内容 |
|-----------|--------|------|
| `0102_mariadb_reference_post_quiz_inception.md` | 1-2 |  MariaDB 精読 |
| `0104_mariadb_dockerfile_post_quiz_inception.md` | 1-4 | MariaDB Dockerfile 理解 |
| `0106_mariadb_entrypoint_post_quiz_inception.md` | 1-6 | MariaDB entrypoint.sh 理解 |
| `0304_wordpress_entrypoint_post_quiz_inception.md` | 3-4 | WordPress entrypoint.sh 理解 |
| `0402_compose_yml_post_quiz_inception.md` | 4-2 | docker-compose.yml 理解 |
| `0404_compose_secrets_post_quiz_inception.md` | 4-4 | Docker secrets 理解 |

---

## 未確認事項（要フォローアップ）

- [ ] Docker secrets: Swarm なしの compose file secrets で要件を満たすか（同期 or 先輩に確認、**M2 Mac 版完成後**）
- [x] ~~Alpine 3.21 が M2 Mac + Vagrant (VMware Fusion) 上で正常動作するか~~ → **2026-03-24 タスク1-1で確認済み**（aarch64, apk-tools 2.14.6, mariadbd 11.4.8-MariaDB）
- [x] ~~penultimate stable version の解釈（3.21 で正しいか、レビュアーとの認識合わせ）~~ → **2026-04-25 Alpine 3.22 で確定**。`docker run --rm alpine:latest cat /etc/alpine-release` → `3.23.4`（最新）、penultimate = 3.22。全 Dockerfile を `FROM alpine:3.22` に統一済み
- [x] ~~**タスク 4-7 継続中（Ubuntu 22.04 Docker restart 問題）**~~: **解消（2026-04-22 `#0037`）**。`docker kill` が restart policy を発動しないのは Docker 1.13（2016）〜の仕様。`sudo kill -9 <PID>` 方式で restart 正常発動を確認。subject L60 要件はクリア。4-7 T10 のブロック解除、T10 は「kill -9 → 自動再起動」で実施。詳細: `dev_docs/vm_restart_docker_autostart.md` 補足節、`session_logs/0037_session_log_inception.md`
- [x] ~~**タスク 0-4（Debian 12 VM 移行、restart 問題由来）**~~: **動機消滅（2026-04-22 `#0037`）**。Debian 移行の主動機だった「restart 不発」は仕様誤解だった。**別動機（Vagrant+VBox poweroff 誤検知、`#0031`）は残るが、タスク 0-9 で Ubuntu 22.04 のまま自動起動解決済みのため優先度低下**。本タスクは**中止**または**「検証ラボ用」として保留**（要ドライバー判断）

---

## バックアップ一覧

| ファイル | 場所 | 内容 |
|---------|------|------|
| `backup_mariadb_Dockerfile_debian_v1` | `dev_docs/` | Debian 版 MariaDB Dockerfile |
| `backup_mariadb_init_sh_debian_v1` | `dev_docs/` | Debian 版 MariaDB init.sh |
