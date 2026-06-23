# Inception ディフェンス総合 Runbook（torinoue）

> 目的: レビュー（ディフェンス）で問われる全項目を、**口頭説明 + 実行コマンド**でひと続きに確認できるようにする。
> 正本は評価シート: [reviewsheet_jp.md](archive/reviewsheet_jp.md) / [evalhub_common_inception_reference_ja.md](archive/evalhub_common_inception_reference_ja.md)。
> 実構成の値（このプロジェクト固有）:
> - ドメイン: `torinoue.42.fr`（`.env` の `DOMAIN_NAME`、`nginx.conf` の `server_name`）
> - DB: database=`wordpress` / user=`wpuser` / パスワードは `secrets/db_password.txt`
> - WP: 管理者=`boss42`(admin) / 編集者=`wpeditor`(editor)
> - ボリューム bind 先: `/home/torinoue/data/mariadb`・`/home/torinoue/data/wordpress`
> - ネットワーク: `torinoue_network`（bridge）
> - 公開ポート: `nginx 443:443`（HTTP 80 は 301 で https へ）

---

## 0. 評価開始前（レビュアーが手実行 / ゼロスタート）

評価シート「General instructions」準拠。Makefile からではなく**ターミナルで手実行**する。

```sh
# 1. Docker 全クリーン
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null

# 2. ホスト bind データ削除（login=torinoue）
sudo rm -rf /home/torinoue/data/*

# 3. bind mount が要求する空ディレクトリを再作成
mkdir -p /home/torinoue/data/mariadb /home/torinoue/data/wordpress

# 4. 空フォルダに clone（評価端末上で）
cd ~ && git clone <repo_url> inception_eval && cd inception_eval

# 5. .env と secrets/*.txt を手作成（リポジトリには含めない）
# 6. ビルド & 起動
make
```

確認ポイント（口頭で言えるように）:
- `.env`・`secrets/` 以外に認証情報・APIキー・パスワードが **Git 内に無い**こと（あれば即0点）。
- `srcs/` がリポジトリ直下、ルートに `Makefile`・`README.md`・`USER_DOC.md`・`DEV_DOC.md`。

---

## 1. プロジェクト概要（口頭説明 / Activity Overview）

平易な言葉で説明できること:

- **Docker と docker compose の仕組み**: Docker は1プロセス=1コンテナのOSレベル仮想化。compose は複数コンテナ・ネットワーク・ボリュームを1ファイルで宣言し一括管理。
- **compose あり/なしの image 利用差**: compose は依存関係（`depends_on`）・ネットワーク・volume・secrets をまとめて起動。`docker run` 単発だと手動で都度指定が必要。
- **VM と比べた Docker の利点**: カーネル共有で軽量・起動が速い・イメージで再現性が高い。VM はゲストOS丸ごとで重い。
- **ディレクトリ構成の妥当性**: `srcs/requirements/<service>/` にサービスごとの Dockerfile・conf・tools を分離。subject の例に沿う。

---

## 2. 構成禁止事項チェック（評価で即終了になる項目）

```sh
# network: host / links: が無いこと、networks があること
grep -nE 'network:\s*host|links:|--link' -r srcs Makefile || echo "OK: 禁止記述なし"
grep -n 'networks:' srcs/docker-compose.yml

# Dockerfile に tail -f / 無限ループ / 'nginx & bash' 等が無いこと
grep -rnE 'tail -f|sleep infinity|/dev/null|/dev/random|& *bash|& *sh' srcs/requirements/*/Dockerfile srcs/requirements/*/tools || echo "OK"

# penultimate 安定版から FROM しているか
grep -n '^FROM' srcs/requirements/*/Dockerfile
```

説明: 各 entrypoint は最後に `exec mariadbd` / `exec php-fpm83 -F` / `nginx -g 'daemon off;'` で **PID1 をフォアグラウンド常駐**させる設計。バックグラウンド放置や無限ループは使っていない。

---

## 3. Simple Setup / NGINX + SSL/TLS

```sh
# コンテナ作成確認
docker compose -f srcs/docker-compose.yml ps

# 80（HTTP）は接続不可（301 リダイレクトのみ、TLSなしでページは返らない）
curl -v http://torinoue.42.fr/ 2>&1 | head -20

# 443 のみアクセス可、TLS v1.2 / v1.3 を実演
openssl s_client -connect torinoue.42.fr:443 -tls1_2 </dev/null 2>&1 | grep -E "Protocol|Cipher|CONNECTED"
openssl s_client -connect torinoue.42.fr:443 -tls1_3 </dev/null 2>&1 | grep -E "Protocol|Cipher"

# HTTPS で WP ページが返る（インストール画面でないこと）
curl -sk https://torinoue.42.fr/ | grep -i "<title>"
```

ブラウザ: `https://torinoue.42.fr` で表示、`http://torinoue.42.fr` では不可。自己署名のため警告は出てよい。

説明できること:
- TLS 終端は nginx（`listen 443 ssl` / `ssl_protocols TLSv1.2 TLSv1.3`）。証明書は `/etc/nginx/ssl/torinoue_server.crt`（自己署名）。
- 80 番は `return 301 https://...` で https に永続リダイレクト。

---

## 4. Docker Basics / Network

```sh
# サービスごとに1 Dockerfile・image 名がサービス名と一致
ls srcs/requirements/*/Dockerfile
docker images | grep -E 'mariadb|wordpress|nginx'   # image: mariadb:42 / wordpress:42 / nginx:42

# ネットワークが存在
docker network ls | grep torinoue_network
docker network inspect torinoue_network --format '{{range .Containers}}{{.Name}} {{end}}'
```

説明: `torinoue_network`（bridge）でコンテナ名解決。nginx→`wordpress:9000`（FastCGI）、wordpress→`mariadb:3306` をサービス名で参照している。

---

## 5. WordPress + php-fpm + Volume

```sh
# コンテナ確認
docker compose -f srcs/docker-compose.yml ps wordpress

# Dockerfile に NGINX が含まれない
grep -i nginx srcs/requirements/wordpress/Dockerfile || echo "OK: nginx なし"

# Volume が /home/torinoue/data/ を指す
docker volume ls
docker volume inspect srcs_wordpress_data --format '{{ .Options.device }}'
```

ブラウザ操作（評価項目）:
- 用意した WordPress ユーザー（編集者 `wpeditor`）でコメント追加できること。
- 管理画面に管理者 `boss42` でログイン（**admin/Admin を含まない名前**）。
- ページを編集 → サイトに反映されることを実演。

---

## 6. MariaDB + Volume（SQL でブログ内容確認 / 初期DB説明）

### 6-1. コンテナに入って SQL を叩く

```sh
# 方法A: コンテナ内シェルに入ってから
docker exec -it mariadb sh
# （コンテナ内）wpuser でアプリDBへ。パスワードは secrets を直接読む
mariadb -u"$MARIADB_USER" -p"$(cat /run/secrets/db_password)" "$MARIADB_DATABASE"

# 方法B: ワンライナー（入らずに実行）
docker exec -it mariadb sh -c \
  'mariadb -u"$MARIADB_USER" -p"$(cat /run/secrets/db_password)" "$MARIADB_DATABASE" -e "SHOW TABLES;"'
```

### 6-2. ブログ内容を SQL で確認

```sql
SHOW TABLES;                          -- wp_ テーブル群が存在 = 初期化済み

-- 投稿（ブログ記事）
SELECT ID, post_title, post_status, post_type
FROM wp_posts
WHERE post_type = 'post';

-- コメント（評価でコメント追加した内容が残っているか）
SELECT comment_ID, comment_author, comment_content, comment_approved
FROM wp_comments;

-- ユーザー（admin/editor が居るか）
SELECT ID, user_login, user_email FROM wp_users;

-- サイト基本設定（URL・タイトル）
SELECT option_name, option_value
FROM wp_options
WHERE option_name IN ('siteurl', 'home', 'blogname');
```

ポイント: 「DB が空でない」＝`SHOW TABLES` で `wp_posts`/`wp_users` 等が返り、`SELECT` で実データが見えること。リブート後（§8）も同じ SQL でデータが残ることを示す。

### 6-3. 初期設定データベースの説明（どう作られたか）

MariaDB 側 `tools/entrypoint.sh` の流れ:
1. **初期化ガード**: `/var/lib/mysql/mysql` が無い初回のみ実行（既存データは壊さない＝再起動で重複作成しない）。
2. `mariadb-install-db` でシステムDB作成 → `mariadbd --skip-networking &` で TCP 無効の一時起動。
3. `mariadb-admin ping` で起動待ち（最大42回ループ）。
4. **unix_socket 認証**で root 接続（OSの mysql ユーザーはパスワード不要）し、以下を SQL 実行:
   - 匿名ユーザー削除・`test` DB 削除（セキュリティ）
   - `CREATE DATABASE IF NOT EXISTS wordpress`
   - `CREATE USER 'wpuser'@'%'`（パスワードは `secrets/db_password`）
   - `GRANT ALL ... ON wordpress.*` → `FLUSH PRIVILEGES`
5. 一時起動を shutdown → `exec mariadbd --user=mysql` で本番起動（PID1）。

WordPress 側 `tools/entrypoint.sh`:
- `mariadb` の ping が通るまで待機 → `wp core download` → `wp config create --dbhost=mariadb:3306 ...` → `wp core install`（URL・タイトル・管理者）→ `wp user create`（編集者）。
- ここで **`wp_` テーブル群（投稿/ユーザー/オプション等）が DB に作成**される。

```sh
# NGINX が含まれないこと・volume 確認
grep -i nginx srcs/requirements/mariadb/Dockerfile || echo "OK: nginx なし"
docker volume inspect srcs_mariadb_data --format '{{ .Options.device }}'
```

---

## 7. データ永続化（Persistence）

```sh
# 1. 事前に WP サイトで変更（コメント追加 / ページ編集）
# 2. VM をリブート
sudo reboot
# 3. 再起動後に compose を再起動
cd ~/inception_eval && make
# 4. データが残っているか（ブラウザ + §6-2 の SQL）
curl -sk https://torinoue.42.fr/ | grep -i "<title>"
```

説明: bind mount（`/home/torinoue/data/...`）にDB実体とWPファイルがあるため、コンテナを作り直してもデータは残る。`restart: always` で VM 再起動後も自動起動。

---

## 8. Configuration Modification（ポート変更ディフェンス）

評価者が「あるサービスの設定（例: port）を変えて」と要求 → **編集 → rebuild → 再アクセス**で動作を示す。

### ケースA: HTTPS 公開ポートをホスト側だけ変更（最小・rebuild 不要）

ホスト側ポートだけ変えるなら `docker-compose.yml` の `ports` 左側を変更。

```yaml
# srcs/docker-compose.yml  nginx:
    ports:
      - "8443:443"   # ← ホスト 8443 に変更（コンテナ内は 443 のまま）
```

```sh
make down && make            # 再作成で反映（image rebuild は不要）
curl -vk https://torinoue.42.fr:8443/ 2>&1 | grep -E "title|HTTP|Protocol"
```

### ケースB: コンテナが listen するポート自体を変更（rebuild あり）

nginx の listen を変える場合は **conf と compose の両方**を直す。

```nginx
# srcs/requirements/nginx/conf/torinoue_nginx.conf
server {
    listen 8443 ssl;          # ← 443 から変更
    ...
}
```

```yaml
# srcs/docker-compose.yml  nginx:
    ports:
      - "8443:8443"           # ← コンテナ側も合わせる
```

```sh
make down
docker compose -f srcs/docker-compose.yml build nginx   # conf を焼き直すため rebuild
make
curl -vk https://torinoue.42.fr:8443/ 2>&1 | grep -E "title|Protocol"
```

### ケースC: DB ポート変更（応用）

`mariadb` の listen ポートを変える場合は MariaDB 設定（`--port` / my.cnf）を変更し、WP 側の接続先 `--dbhost=mariadb:3306` も合わせる。`wp-config.php` は初回生成後ガードされるため、`wp config set DB_HOST mariadb:<newport>` か volume 削除で再生成が必要。**まず A/B で説明し、要求があれば触れる**のが安全。

口頭で言うこと: 「設定を変えたら `make down` → `build`（conf/Dockerfile を変えた場合）→ `up`。ホスト側ポートだけなら再作成のみ」。

---

## 9. ありがちな質問への即答メモ

- **なぜ secrets と .env を分ける?** パスワード等の機密は `secrets/`（Git 管理外・`/run/secrets/` にマウント）、非機密の設定値は `.env`。
- **PID1 をフォアグラウンドにする理由?** コンテナは PID1 が終了すると停止するため。各サービスを `exec` で前面常駐させている。
- **admin 名が boss42 の理由?** 評価規則で username に `admin`/`Admin` を含めてはいけないため。
- **restart: always の意味?** クラッシュ時・VM再起動時に自動再起動。永続化要件を満たす。

---

## 関連ドキュメント

- 評価シート: [reviewsheet_jp.md](archive/reviewsheet_jp.md)
- 検証コマンド集: [0424eval_setup_runbook.md](0424eval_setup_runbook.md) / [0424live_coding.md](0424live_coding.md)
- VMレビュー構成: [vm_review_setup_runbook.md](vm_review_setup_runbook.md)
