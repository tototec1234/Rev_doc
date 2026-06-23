# EvalHub「Inception」評価シート和訳（参考）

- **正本**: [42 EvalHub – Inception（英語）](https://www.42evalhub.com/common/inception)
- **英語スナップショット**: [evalhub_common_inception_reference.md](evalhub_common_inception_reference.md)
- **注意**: 和訳は理解補助用。評価・防御の根拠は必ず公式（EvalHub／課題PDF）を参照すること。

---

## チーム規模

### Scale for project Inception

**1 チームあたり評価する学生は 1 名**

---

## はじめに（Introduction）

評価プロセス全体を通じ、礼儀正しく、敬意を持ち、建設的であること。コミュニティの健全性はそれにかかっている。

評価対象の学生／グループとともに、プロジェクトの不具合の可能性を特定する。見つかった問題については時間をかけて議論する。

同僚が課題指示や機能範囲の理解を異なって解釈している可能性もある。常にオープンな心で、できる限り正直に採点する。ピア評価が真剣に行われて初めて教育は意味を持つ。

---

## ガイドライン（Guidelines）

- 評価するのは、対象学生／グループが Git リポジトリに提出した成果物のみ。
- リポジトリが本人（たち）のものか再確認する。課題が期待どおりか確認する。空のフォルダで `git clone` されているか確認する。
- 公式リポジトリの内容ではないものを評価させる悪意のあるエイリアスがないか注意深く確認する。
- 該当する場合、採点を楽にするスクリプト（テスト用・自動化用）は事前に一緒に確認し、不意を避ける。
- 自分がまだ課題を完了していない場合は、評価開始前に課題全文を読む。
- 空リポジトリ、動作しないプログラム、Norm 違反、不正行為などはフラグで報告する。これらの場合評価は終了し最終点は 0（不正の場合は -42）。ただし不正以外では、将来同じ過ちを繰り返さないよう、提出物を一緒に見返すことを強く推奨する。

---

## 添付（Attachments）

- subject.pdf

---

## 予備審査（Preliminaries）

不正が疑われる場合、ここで評価は終了する。「Cheat」フラグで報告する。冷静かつ賢明に判断し、このボタンは慎重に使うこと。

### 予備テスト（Preliminary tests）

- 認証情報、API キー、環境変数は評価中はすべて `.env` 内に置くこと。評価で作成した `.env` の外に、Git リポジトリ内に認証情報や API キーが存在する場合、評価は停止し点は 0。
- 防御は評価対象の学生／グループが在席している場合のみ可能。知識共有で全員が学ぶため。
- 提出がない（またはファイル・ディレクトリ・ファイル名が誤り）の場合は点 0 で評価終了。
- 本課題では、**評価対象の端末上で**相手の Git リポジトリを clone する必要がある。

（評価シート上の Yes / No は省略）

---

## 一般指示（General instructions）

評価プロセス全体で、要件の確認方法が分からない場合は、評価される学生が手助けする。

- アプリ設定に必要なファイルはすべて **`srcs` フォルダ内**にあること。`srcs` はリポジトリ**ルート**直下にあること。
- リポジトリ**ルート**に **Makefile** があること。
- 評価開始前にターミナルで次を実行すること:  
  `"docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null"`
- `docker-compose.yml` を読む。`network: host` や `links:` があってはならない。あれば評価はここで終了。
- `docker-compose.yml` を読む。`network(s)` が**含まれている**こと。なければ評価はここで終了。
- Makefile および Docker を使うすべてのスクリプトを調べる。`--link` があってはならない。あれば評価はここで終了。
- Dockerfile を調べる。ENTRYPOINT 部分に `tail -f` やバックグラウンド実行のコマンドがあってはならない。スクリプト実行以外に `bash` や `sh` だけが使われている場合も同様（例: `nginx & bash` や `bash` のみ）。
- Dockerfile を調べる。コンテナは **Alpine または Debian の penultimate（1つ前の）安定版**からビルドされていること。
- エントリポイントがスクリプトの場合（例: `ENTRYPOINT ["sh", "my_entrypoint.sh"]`）、バックグラウンドでプログラムを走らせていないこと（例: `nginx & bash`）。
- リポジトリ内のすべてのスクリプトを調べる。無限ループを走らせるものがあってはならない。禁止例: `sleep infinity`, `tail -f /dev/null`, `tail -f /dev/random`
- Makefile を実行する。

---

## 必須パート（Mandatory part）

Docker Compose を用いた複数サービスからなる小規模インフラ。以下すべてが正しいこと。

### プロジェクト概要（Project overview）

対象者が平易な言葉で説明する:

- Docker と docker compose の動き
- docker compose あり／なしで Docker イメージを使う違い
- VM に比べた Docker の利点
- 本課題で要求されるディレクトリ構成の妥当性（例は課題 PDF にある）

### シンプルセットアップ（Simple setup）

- NGINX は **443 のみ**アクセス可能であること。確認後ページを開く。
- SSL/TLS 証明書が使われていること。
- WordPress が正しくインストール・設定済み（インストール画面が出ないこと）。ブラウザで `https://login.42.fr`（login は対象学生のログイン）を開く。`http://login.42.fr` ではアクセスできないこと。期待どおりでなければ評価はここで終了。

### Docker 基礎（Docker Basics）

- Dockerfile を確認。**サービスごとに 1 つ**の Dockerfile。空であってはならない。欠けていれば評価終了。
- 対象者が**自分で** Dockerfile を書き、**自分で** イメージをビルドしていること。完成品イメージの利用や DockerHub 等の利用は禁止。
- すべてのコンテナが **Alpine／Debian の penultimate 安定版**からビルドされていること。`FROM alpine:X.X.X` または `FROM debian:XXXXX`、または**ローカルイメージ**で始まらなければ評価終了。
- Docker イメージ名は対応する**サービス名と同じ**であること。違えば評価終了。
- Makefile が docker compose で**すべてのサービス**を立ち上げること。compose でビルドされ、クラッシュがないこと。違えば評価終了。

### Docker ネットワーク（Docker Network）

- `docker-compose.yml` で docker-network が使われていることを確認。そのうえで `docker network ls` を実行し、ネットワークが見えること。
- 対象者が docker-network を平易に説明できること。上記のいずれかが満たされなければ評価終了。

### NGINX と SSL/TLS（NGINX with SSL/TLS）

- Dockerfile があること。
- `docker compose ps` でコンテナが作成されていること（必要なら `-p` 可）。
- HTTP（80）でアクセスを試し、**接続できない**こと。
- ブラウザで `https://login.42.fr/` を開く（login は対象学生）。表示は設定済み WordPress（インストール画面でないこと）。
- **TLS v1.2／v1.3** の使用が必須で、実演できること。証明書は信頼済みである必要はない。自己署名の警告はあり得る。説明・実態が明確でなければ評価終了。

### WordPress（php-fpm）とボリューム（WordPress with php-fpm and its volume）

- Dockerfile があること。
- Dockerfile に **NGINX が含まれていない**こと。
- `docker compose ps` でコンテナが作成されていること（`-p` 可）。
- ボリュームがあること。`docker volume ls` のあと `docker volume inspect <...>` で、標準出力に **`/home/login/data/`** を含むパスがあること（login は対象学生）。
- 用意された WordPress ユーザーでコメント追加できること。
- 管理画面に管理者でログイン。管理者ユーザー名に `admin` や `Admin` を含んではならない（例: admin, administrator, Admin-login, admin-123 等）。
- 管理画面からページを編集し、サイト上で更新が反映されること。

### MariaDB とボリューム（MariaDB and its volume）

- Dockerfile があること。
- Dockerfile に **NGINX が含まれていない**こと。
- `docker compose ps` でコンテナが作成されていること。
- ボリューム: `docker volume inspect` の結果に **`/home/login/data/`** を含むパスがあること。
- DB へのログイン方法を説明できること。DB が空でないこと。

### 永続化（Persistence!）

- **仮想マシンをリブート**する。再起動後、再度 docker compose を起動する。すべて動作し、WordPress と MariaDB が設定済みであること。以前 WP サイトで行った変更が残っていること。

---

## ボーナス（Bonus）

**必須パートが完全に完璧**で、かつ想定外・誤用に対するエラー処理が適切な場合にのみ**ボーナスを評価**する。必須が防御で通っていなければボーナスは**完全に無視**。

課題で認められたボーナスごとに 1 点。各追加サービスの実装・動作を確認・テストする。自由選択サービスは、動作と有用性を平易に説明してもらう。

0（失敗）〜5（優秀）で評価。

---

## 出典メタ情報

- 英語原文スナップショット: [evalhub_common_inception_reference.md](evalhub_common_inception_reference.md)
- 一次 URL: https://www.42evalhub.com/common/inception
- 和訳作成: 2026-04-24（チャット上の補助翻訳。公式の日本語版があればそちらを優先）
