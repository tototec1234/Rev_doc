# 評価前セットアップ手順（防御用ランブック）

出典: https://www.42evalhub.com/common/inception  
作成: 2026-04-24

---

## Step 1: Docker 環境クリーン（EvalHub 指定コマンド・一字一句コピペ）

```bash
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null
```

---

## Step 2: data ディレクトリ削除とゼロ再作成

```bash
# data/ ディレクトリのオーナーを torinoue に戻す
sudo chown torinoue:torinoue /home/torinoue/data

# その後 mkdir
mkdir -p /home/torinoue/data/mariadb
mkdir -p /home/torinoue/data/wordpress

# 確認
ls -la /home/torinoue/data/
```

> ※ `rm -rf` でディレクトリごと消す（`/*` は隠しファイルが残る可能性あり）  
> ※ `mkdir -p` で再作成しないと compose の bind mount が失敗する

---

## Step 3: 評価マシン上で git clone（空ディレクトリで）

```bash
cd ~
git clone https://github.com/tototec1234/torinoue_inception.git inception_eval
cd inception_eval
```

---

## Step 4: .env 作成（評価時に手作業）

```bash
cp srcs/.env.example srcs/.env
vim srcs/.env
# YOUR_LEARNER_USERNAME=torinoue  ← 評価マシンのログイン名に変更
# パスワード類は評価用の値を設定
```

---

## Step 5: secrets 手作成（評価時に手作業）

```bash
echo "wppassword"      > secrets/db_password.txt
echo "rootpassword" > secrets/db_root_password.txt
echo "wpcredentialspassword" > secrets/wp_admin_password.txt
echo "wpeditorpass" > secrets/wp_editor_password.txt
```

---

## Step 6: make up（ビルド＋起動）

```bash
make up
```

> VirtualBox 共有フォルダ上では BuildKit が失敗することがある。その場合:
> ```bash
> DOCKER_BUILDKIT=0 COMPOSE_DOCKER_CLI_BUILD=0 make up
> ```

---

## Step 7: 起動確認（評価シート対応コマンド）

```bash
# コンテナ起動確認
docker compose -f ./srcs/docker-compose.yml ps

# ボリューム確認（/home/login/data/ が含まれるか）
docker volume ls
docker volume inspect srcs_mariadb_data

# DB ログイン + テーブル確認（空でない）
docker exec --interactive --tty mariadb sh -c \
  'mariadb -u"$MARIADB_USER" -p"$(cat /run/secrets/db_password)" wordpress -e "SHOW TABLES;"'

# TLS バージョン実演
openssl s_client -connect localhost:443 -tls1_2 </dev/null 2>&1 \
  | grep --extended-regexp "Protocol|Cipher|CONNECTED"

# 80 番が閉じているか
curl --verbose http://localhost:80/ 2>&1 | head -5

# HTTPS で WP ページが返るか
curl --silent --insecure https://localhost/ | grep "<title>"
```

---

## Step 8: Persistence テスト（評価シート「Persistence!」対応）

```bash
# 1. WP サイトで何か変更（コメント追加・ページ編集）しておく
# 2. VM をリブート
sudo reboot

# 3. 再起動後、make up
cd ~/inception_eval
make up

# 4. curl で WP が返るか・変更が残っているか確認
curl --silent --insecure https://localhost/ | grep "<title>"
```
