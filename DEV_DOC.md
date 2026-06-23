# DEV_DOC - 開発者向け技術ドキュメント

## 環境構築手順

### 1. VM セットアップ

環境によって手順が異なる。

#### 1-1. Mac 開発環境（Vagrant + VMware Fusion）

**前提**: Vagrant + VMware Fusion がインストール済み

```bash
# VM 起動（srcs/vm ディレクトリで）
cd srcs/vm
vagrant up
vagrant ssh
```

#### 1-2. 校舎環境（VirtualBox + `srcs/vm/Makefile`）

**前提**: VirtualBox 7.0.26 がホストにインストール済み。`VBoxManage` がユーザー権限で利用可能。

> Vagrant は Mac 専用のため校舎では使用しない。代わりに `srcs/vm/Makefile` で VBoxManage 操作を定型化している。
> 詳細手順: [dev_docs/vm_setup_manual.md](dev_docs/vm_setup_manual.md) / レビュー時 2VM 構成: [dev_docs/vm_review_setup_runbook.md](dev_docs/vm_review_setup_runbook.md)

**VM 一覧・状態確認（ホスト側）**

```bash
make -C srcs/vm list-vms
make -C srcs/vm list-running
make -C srcs/vm status VM=0417Inception_vm
```

**VM 起動・SSH・停止（ホスト側）**

```bash
make -C srcs/vm start VM=0417Inception_vm
make -C srcs/vm ssh SSH_PORT=3322          # server VM
make -C srcs/vm start VM=Clone_Inception  # client VM（レビュー時）
make -C srcs/vm ssh SSH_PORT=3323          # client VM（レビュー時）
make -C srcs/vm stop VM=0417Inception_vm
make -C srcs/vm stop-force VM=0417Inception_vm   # 強制停止
```
VM内で課題を`git clone <ripo> /path/to/torinoue_inception`　してから
```bash
cd /path/to/torinoue_inception
```

**評価用確認コマンド（VM 内 / `srcs/vm/Makefile` 経由）**

```bash
make -C srcs/vm eval-tls    # TLS バージョン確認
make -C srcs/vm eval-port   # HTTP→HTTPS リダイレクト確認
make -C srcs/vm eval-wp     # WordPress タイトル応答確認
make -C srcs/vm eval-db     # MariaDB テーブル確認
```

**EvalHub General instructions — 評価開始前にレビュアーがターミナルで手実行（Makefileから実行しない）**
```bash
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null
```

上記の結果を踏まえて、必要であれば
```bash
make -C srcs/vm eval-wp     # WordPress タイトル応答確認
make -C srcs/vm eval-db     # MariaDB テーブル確認
```

> レビュー時 2VM 構成（server: `0417Inception_vm` / client: `Clone_Inception`）のネットワーク設定・疎通テストは [dev_docs/vm_review_setup_runbook.md](dev_docs/vm_review_setup_runbook.md) を参照。

### 2. Docker 環境準備（VM 内）

```bash
# Docker インストール確認
docker --version
docker compose version

# 既存データディレクトリを削除（クリーンインストール時のみ実行）
# ※ 既存データを残したい場合はスキップ
sudo rm -rf /home/torinoue/data/mariadb
sudo rm -rf /home/torinoue/data/wordpress

# データディレクトリ作成
mkdir -p /home/torinoue/data/mariadb
mkdir -p /home/torinoue/data/wordpress
```

### 3. secrets ファイル作成

```bash
# 各パスワードを設定（改行なし）
echo -n "db_password_here" > secrets/db_password.txt
echo -n "db_root_password_here" > secrets/db_root_password.txt
echo -n "wp_admin_password_here" > secrets/wp_admin_password.txt
echo -n "wp_editor_password_here" > secrets/wp_editor_password.txt
```

### 4. .env 確認

```bash
# srcs/.env の YOUR_LEARNER_USERNAME を確認
cat srcs/.env
```

---

## ビルド・起動

### Makefile ターゲット

| ターゲット | 説明 |
|-----------|------|
| `make` / `make all` / `make up` | ビルド＆起動 |
| `make build` | イメージのみビルド（`--no-cache`） |
| `make up-no-build` | 既存イメージで起動 |
| `make down` | コンテナ停止 |
| `make down-v` | コンテナ＆ボリューム削除 |
| `make re` | down → up |
| `make curl-https` | TLS 接続テスト |
| `make inspect-<service>` | コンテナ状態確認 |

### 初回ビルド

```bash
make up
```

BuildKit 無効化済み（`DOCKER_BUILDKIT=0`）のため、従来のビルドログが表示される。

### リビルド

```bash
# キャッシュなしで再ビルド
make build

# コンテナ再起動
make re
```

---

## コンテナ管理

### ディレクトリ構造

```
srcs/
├── docker-compose.yml
├── .env
└── requirements/
    ├── mariadb/
    │   ├── Dockerfile
    │   ├── conf/zaphod-mariadb.cnf
    │   └── tools/entrypoint.sh
    ├── nginx/
    │   ├── Dockerfile
    │   └── conf/torinoue_nginx.conf
    └── wordpress/
        ├── Dockerfile
        ├── conf/www.conf
        ├── conf/docker-php-memlimit.ini
        └── tools/entrypoint.sh
```

### 各コンテナの起動フロー

#### MariaDB

1. `entrypoint.sh` が `/var/lib/mysql/mysql` の存在をチェック
2. 未初期化なら `mariadb-install-db` 実行
3. 一時起動（`--skip-networking`）で DB/User 作成
4. `exec mariadbd --user=mysql` で PID 1 として本番起動

#### WordPress

1. MariaDB への ping 待機（最大 42 秒）
2. `wp core download`（初回のみ）
3. `wp config create`（初回のみ）
4. `wp core install` + `wp user create`（初回のみ）
5. `exec php-fpm83 -F` でフォアグラウンド起動

#### NGINX

1. Dockerfile 内で自己署名証明書生成
2. `nginx -g "daemon off;"` でフォアグラウンド起動

### デバッグコマンド

```bash
# コンテナ内シェル
docker exec -it mariadb sh
docker exec -it wordpress sh
docker exec -it nginx sh

# ログ確認
docker logs -f mariadb
docker logs -f wordpress
docker logs -f nginx

# DB 接続（コンテナ内から）
docker exec -it mariadb mariadb -u wpuser -p wordpress
```

---

## データ永続化

### ボリューム設計

```yaml
volumes:
  mariadb_data:
    driver: local
    driver_opts:
      device: /home/${YOUR_LEARNER_USERNAME}/data/mariadb
      o: bind
      type: none

  wordpress_data:
    driver: local
    driver_opts:
      device: /home/${YOUR_LEARNER_USERNAME}/data/wordpress
      o: bind
      type: none
```

**設計理由**:
- Named Volume + bind の組み合わせで Docker 管理と永続化を両立
- `type: none` は既存のファイルシステム（ext4 等）をそのまま使用する指定
- VM 再起動後もデータが保持される

### バックアップ・リストア

```bash
# バックアップ
sudo tar -czvf backup.tar.gz /home/torinoue/data/

# リストア
sudo tar -xzvf backup.tar.gz -C /
```

### クリーンスタート

```bash
make down-v
sudo rm -rf /home/torinoue/data/mariadb/*
sudo rm -rf /home/torinoue/data/wordpress/*
make up
```

---

## ネットワーク

### 構成

```yaml
networks:
  torinoue_network:
    driver: bridge
```

- コンテナ間は名前解決（`mariadb`, `wordpress`）で通信
- 外部公開は NGINX の 443 ポートのみ

### 確認コマンド

```bash
# ネットワーク一覧
docker network ls

# ネットワーク詳細
docker network inspect srcs_torinoue_network

# コンテナ間の疎通確認（wordpress から mariadb へ）
docker exec wordpress ping -c 3 mariadb
```

---

## TLS 設定

### 証明書

- 種類: 自己署名証明書（RSA 2048bit）
- 有効期限: 365 日
- 生成場所: NGINX Dockerfile 内
- 保存先: `/etc/nginx/ssl/`

### TLS バージョン

```nginx
ssl_protocols TLSv1.2 TLSv1.3;
```

TLSv1.0/1.1 は無効化。

### 確認

```bash
# TLS バージョン確認
curl -vk https://127.0.0.1 2>&1 | grep "SSL connection"
# 出力例: * SSL connection using TLSv1.3
```

---

## restart policy

```yaml
restart: always
```

**動作**:
- コンテナがクラッシュした場合、自動再起動
- `docker kill` は「正常終了」扱いのため再起動しない（Docker 1.13〜の仕様）
- クラッシュ再現テストには `sudo kill -9 <PID>` を使用

```bash
# PID 確認
docker inspect mariadb --format '{{.State.Pid}}'

# クラッシュ再現
sudo kill -9 <PID>

# 再起動確認
docker ps
```

---

## 関連ドキュメント

- [README.md](README.md) - プロジェクト概要・設計判断・Resources
- [USER_DOC.md](USER_DOC.md) - ユーザー向け操作ガイド
- [dev_docs/references.md](dev_docs/references.md) - 一次資料・参考資料 クロスリファレンス（フェーズ・セッション対応）
- [dev_docs/vm_setup_manual.md](dev_docs/vm_setup_manual.md) - VM セットアップ詳細
- [dev_docs/vm_restart_docker_autostart.md](dev_docs/vm_restart_docker_autostart.md) - 自動起動設定
