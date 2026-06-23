# USER_DOC - ユーザー向け操作ガイド

## サービス概要

本システムは以下の 3 つのコンテナで構成される WordPress サイト。

| サービス | 役割 | ポート |
|---------|------|--------|
| **NGINX** | リバースプロキシ、TLS 終端 | 443 (HTTPS) |
| **WordPress** | PHP-FPM によるブログエンジン | 9000 (内部) |
| **MariaDB** | データベース | 3306 (内部) |

アクセス URL: `https://torinoue.42.fr`（または `https://127.0.0.1`）

---

## 起動・停止

### 前提条件

- VM が起動していること
- Docker と Docker Compose がインストール済みであること
- `/home/torinoue/data/mariadb` と `/home/torinoue/data/wordpress` ディレクトリが存在すること

### 起動

```bash
# プロジェクトルートで
make up
```

初回起動時は自動的にイメージがビルドされる。

### 停止

```bash
# コンテナを停止（データは保持）
make down

# コンテナとボリュームを停止・削除（データも削除）
make down-v
```

### 再起動

```bash
# down → up
make re
```

### 状態確認

```bash
# 各コンテナの状態確認
make inspect-nginx
make inspect-wordpress
make inspect-mariadb
```

---

## アクセス方法

### ブラウザからアクセス

1. VM 内で Firefox を起動できる場合:
   ```bash
   make browser
   ```

2. ホスト OS からアクセスする場合:
   - VM のポートフォワーディング設定を確認
   - ブラウザで `https://127.0.0.1` にアクセス

3. 自己署名証明書の警告が表示される場合は「危険を承知で続行」を選択

### CLI からアクセス確認

```bash
make curl-https
```

出力例:
```
* Connected to 127.0.0.1 (127.0.0.1) port 443
* SSL connection using TLSv1.3
...
```

---

## 認証情報管理

### WordPress ユーザー

| 役割 | ユーザー名 | 権限 |
|------|-----------|------|
| 管理者 | `boss42` | Administrator |
| 編集者 | `wpeditor` | Editor |

パスワードは `/secrets/` ディレクトリ内のファイルで管理:
- `wp_admin_password.txt` - 管理者パスワード
- `wp_editor_password.txt` - 編集者パスワード

### データベース

| 項目 | 値 |
|------|-----|
| データベース名 | `wordpress` |
| ユーザー名 | `wpuser` |
| パスワードファイル | `/secrets/db_password.txt` |
| root パスワードファイル | `/secrets/db_root_password.txt` |

### secrets ファイルの作成（初回セットアップ時）

```bash
# secrets ディレクトリ作成
mkdir -p secrets

# 各パスワードファイルを作成（改行なし）
echo -n "your_db_password" > secrets/db_password.txt
echo -n "your_db_root_password" > secrets/db_root_password.txt
echo -n "your_wp_admin_password" > secrets/wp_admin_password.txt
echo -n "your_wp_editor_password" > secrets/wp_editor_password.txt
```

**重要**: secrets ディレクトリは `.gitignore` で除外されており、リポジトリにはコミットされない。

---

## トラブルシューティング

### コンテナが起動しない

```bash
# ログ確認
docker compose -f srcs/docker-compose.yml logs

# 特定コンテナのログ
docker logs mariadb
docker logs wordpress
docker logs nginx
```

### データベース接続エラー

1. MariaDB コンテナが起動しているか確認
2. secrets ファイルが正しく作成されているか確認
3. `.env` の `MARIADB_DATABASE`, `MARIADB_USER` が正しいか確認

### 502 Bad Gateway

WordPress (php-fpm) が起動完了する前に NGINX がリクエストを受けた場合に発生。数秒待って再アクセス。

### クリーンスタート

```bash
# 全データを削除して最初からやり直す
make down-v
sudo rm -rf /home/torinoue/data/mariadb
sudo rm -rf /home/torinoue/data/wordpress
mkdir -p /home/torinoue/data/mariadb
mkdir -p /home/torinoue/data/wordpress
make up
```

---

## 関連ドキュメント

- [README.md](README.md) - プロジェクト概要・設計判断・Resources
- [DEV_DOC.md](DEV_DOC.md) - 開発者向け技術ドキュメント
- [dev_docs/references.md](dev_docs/references.md) - 一次資料・参考資料 クロスリファレンス（フェーズ・セッション対応）
