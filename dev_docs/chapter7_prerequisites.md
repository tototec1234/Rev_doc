# Chapter VII: Prerequisites for validation

## 課題書

既存の要件に加えて、以下のドキュメントファイルがリポジトリのルートに存在する必要があります。

*原文: In addition to the existing requirements, the following documentation files must be present at the root of your repository.*

それらはMarkdown形式（.md）で記述する必要があります。

*原文: They must be written in Markdown format (.md).*

- USER_DOC.md — ユーザードキュメント

  *原文: USER_DOC.md — User documentation*

- このファイルは、明確で簡単な用語で、エンドユーザーまたは管理者が以下を実行する方法を説明する必要があります：

  *原文: This file must explain, in clear and simple terms, how an end user or administrator can:*

  - スタックによって提供されるサービスを理解する。

    *原文: Understand what services are provided by the stack.*

  - プロジェクトを開始および停止する。

    *原文: Start and stop the project.*

  - ウェブサイトと管理パネルにアクセスする。

    *原文: Access the website and the administration panel.*

  - 資格情報を見つけて管理する。

    *原文: Locate and manage credentials.*

  - サービスが正しく実行されていることを確認する。

    *原文: Check that the services are running correctly.*

- DEV_DOC.md — 開発者ドキュメント

  *原文: DEV_DOC.md — Developer documentation*

- このファイルは、開発者が以下を実行する方法を説明する必要があります：

  *原文: This file must describe how a developer can:*

  - 最初から環境をセットアップする（前提条件、設定ファイル、シークレット）。

    *原文: Set up the environment from scratch (prerequisites, configuration files, secrets).*

  - MakefileとDocker Composeを使用してプロジェクトをビルドおよび起動する。

    *原文: Build and launch the project using the Makefile and Docker Compose.*

  - コンテナとボリュームを管理するための関連コマンドを使用する。

    *原文: Use relevant commands to manage the containers and volumes.*

  - プロジェクトデータが保存される場所と、それがどのように永続化するかを特定する。

    *原文: Identify where the project data is stored and how it persists.*

---

## 実装のヒント

### USER_DOC.mdの構造例

```markdown
# User Documentation

## Overview

This infrastructure provides the following services:
- **NGINX**: Web server and reverse proxy (port 443)
- **WordPress**: Content Management System accessible via web browser
- **MariaDB**: Database server for WordPress data

## Starting the Project

1. Navigate to the project directory
2. Run `make` or `make build` to build the Docker images
3. Run `make up` to start all services
4. Wait for all containers to be ready (about 30 seconds)

## Stopping the Project

Run `make down` to stop all containers.

## Accessing the Website

1. Open your web browser
2. Navigate to `https://login.42.fr` (replace `login` with your username)
3. Accept the self-signed certificate warning if prompted
4. You should see the WordPress installation page

## Accessing the Administration Panel

1. Go to `https://login.42.fr/wp-admin`
2. Log in with your WordPress administrator credentials
3. The credentials can be found in the `secrets/credentials.txt` file

## Managing Credentials

### Finding Credentials

All credentials are stored in the `secrets/` directory:
- `secrets/credentials.txt`: WordPress administrator credentials
- `secrets/db_password.txt`: MariaDB user password
- `secrets/db_root_password.txt`: MariaDB root password

### Changing Credentials

⚠️ **Warning**: Changing credentials after initial setup requires database updates.

1. Update the files in `secrets/` directory
2. Update the `.env` file in `srcs/` directory
3. Rebuild and restart the containers: `make re`

## Checking Service Status

### Using Docker Commands

```bash
# Check if all containers are running
docker ps

# Check logs for a specific service
docker-compose -f srcs/docker-compose.yml logs [service_name]

# Check all logs
docker-compose -f srcs/docker-compose.yml logs
```

### Expected Output

When running `docker ps`, you should see three containers:
- `nginx`
- `wordpress`
- `mariadb`

All should show "Up" status.

### Troubleshooting

If a service is not running:
1. Check the logs: `docker-compose -f srcs/docker-compose.yml logs [service_name]`
2. Restart the service: `docker-compose -f srcs/docker-compose.yml restart [service_name]`
3. If issues persist, rebuild: `make re`
```

### DEV_DOC.mdの構造例

```markdown
# Developer Documentation

## Prerequisites

Before setting up the project, ensure you have the following installed:
- **Docker** (version 20.10 or higher)
- **Docker Compose** (version 2.0 or higher)
- **Make** (GNU Make 3.81 or higher)
- **Git**

### Installation on Ubuntu/Debian

```bash
# Install Docker
sudo apt-get update
sudo apt-get install docker.io docker-compose make git

# Add your user to docker group (optional, to avoid sudo)
sudo usermod -aG docker $USER
```

### Installation on macOS

```bash
# Install Homebrew if not already installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Docker Desktop
brew install --cask docker

# Install Make and Git
brew install make git
```

## Configuration Files

### .env File

Create `srcs/.env` with the following variables:

```env
DOMAIN_NAME=login.42.fr
MYSQL_DATABASE=wordpress
MYSQL_USER=wpuser
MYSQL_PASSWORD_FILE=/run/secrets/db_password
MYSQL_ROOT_PASSWORD_FILE=/run/secrets/db_root_password
```

Replace `login` with your 42 username.

### Secrets Directory

Create a `secrets/` directory at the root with the following files:

1. **db_password.txt**: MariaDB user password (one line, no newline)
2. **db_root_password.txt**: MariaDB root password (one line, no newline)
3. **credentials.txt**: WordPress admin credentials (format: `username:password`)

Example:
```bash
echo "mypassword123" > secrets/db_password.txt
echo "rootpassword456" > secrets/db_root_password.txt
echo "wpadmin:adminpass789" > secrets/credentials.txt
```

⚠️ **Important**: Never commit these files to Git. Add `secrets/` to `.gitignore`.

## Building and Launching

### Using Makefile

```bash
# Build all images
make build

# Start all services
make up

# Build and start (recommended for first time)
make
```

### Manual Docker Compose Commands

```bash
cd srcs
docker-compose build
docker-compose up -d
```

### Makefile Targets

- `make` or `make all`: Build and start all services
- `make build`: Build Docker images
- `make up`: Start containers
- `make down`: Stop containers
- `make clean`: Remove containers, images, and volumes
- `make re`: Clean and rebuild everything

## Managing Containers and Volumes

### Container Management

```bash
# List running containers
docker ps

# List all containers (including stopped)
docker ps -a

# View logs
docker-compose -f srcs/docker-compose.yml logs [service_name]

# Restart a service
docker-compose -f srcs/docker-compose.yml restart [service_name]

# Stop all services
make down
# or
docker-compose -f srcs/docker-compose.yml down
```

### Volume Management

```bash
# List volumes
docker volume ls

# Inspect a volume
docker volume inspect inception_wordpress_data
docker volume inspect inception_mariadb_data

# Remove volumes (⚠️ deletes data)
docker volume rm inception_wordpress_data inception_mariadb_data
```

### Network Management

```bash
# List networks
docker network ls

# Inspect network
docker network inspect inception_inception
```

## Data Persistence

### Volume Locations

Data is stored in named volumes, which are mounted to:
- **WordPress files**: `/home/login/data/wordpress`
- **MariaDB data**: `/home/login/data/mariadb`

Replace `login` with your username.

### Backup

To backup your data:

```bash
# Backup WordPress files
sudo cp -r /home/login/data/wordpress /path/to/backup/wordpress_backup

# Backup MariaDB
docker-compose -f srcs/docker-compose.yml exec mariadb mysqldump -u root -p wordpress > backup.sql
```

### Restore

To restore from backup:

```bash
# Restore WordPress files
sudo cp -r /path/to/backup/wordpress_backup/* /home/login/data/wordpress/

# Restore MariaDB
docker-compose -f srcs/docker-compose.yml exec -T mariadb mysql -u root -p wordpress < backup.sql
```

## Development Workflow

1. **Initial Setup**
   ```bash
   git clone <repository>
   cd Inception
   # Create .env and secrets files
   make
   ```

2. **Making Changes**
   ```bash
   # Edit files
   # Rebuild affected services
   docker-compose -f srcs/docker-compose.yml build [service_name]
   docker-compose -f srcs/docker-compose.yml up -d [service_name]
   ```

3. **Testing**
   ```bash
   # Check logs
   docker-compose -f srcs/docker-compose.yml logs -f
   
   # Test website
   curl -k https://login.42.fr
   ```

4. **Cleanup**
   ```bash
   make clean  # Removes everything
   make re     # Clean and rebuild
   ```
```

### 重要なポイント

1. **USER_DOC.md**
   - エンドユーザー向けに簡単な言葉で
   - 手順を明確に
   - トラブルシューティングを含める

2. **DEV_DOC.md**
   - 開発者向けに技術的な詳細を
   - コマンド例を含める
   - データの永続化方法を説明

---

## レビュー対策

### チェックリスト

#### USER_DOC.md
- [ ] 提供されるサービスが説明されている
- [ ] プロジェクトの開始方法が記載されている
- [ ] プロジェクトの停止方法が記載されている
- [ ] ウェブサイトへのアクセス方法が記載されている
- [ ] 管理パネルへのアクセス方法が記載されている
- [ ] 資格情報の場所が記載されている
- [ ] 資格情報の管理方法が記載されている
- [ ] サービス状態の確認方法が記載されている
- [ ] 明確で簡単な用語で書かれている

#### DEV_DOC.md
- [ ] 前提条件が記載されている
- [ ] 環境セットアップ手順が記載されている
- [ ] 設定ファイルの説明がある
- [ ] シークレットの設定方法が記載されている
- [ ] Makefileの使用方法が記載されている
- [ ] Docker Composeの使用方法が記載されている
- [ ] コンテナ管理コマンドが記載されている
- [ ] ボリューム管理コマンドが記載されている
- [ ] データの保存場所が記載されている
- [ ] データの永続化方法が説明されている

### よくある質問と回答

1. **Q: USER_DOCとDEV_DOCの違いは？**
   - A: USER_DOCはエンドユーザー向け（使い方中心）、DEV_DOCは開発者向け（技術的詳細中心）

2. **Q: どちらも英語で書く必要があるか？**
   - A: 課題書には明記されていませんが、READMEが英語なので、統一性のため英語推奨

3. **Q: コマンド例は必須か？**
   - A: 必須ではありませんが、実用的なドキュメントにするために推奨

### 評価時の注意点

1. **完全性**
   - 必須項目がすべて含まれているか
   - 各セクションが適切に記述されているか

2. **正確性**
   - コマンドが実際に動作するか
   - パスやファイル名が正しいか

3. **可読性**
   - 明確で簡単な用語（USER_DOC）
   - 技術的な詳細（DEV_DOC）
   - 適切なフォーマット

### よくある失敗パターン

1. **USER_DOCが技術的すぎる**
   - エンドユーザー向けに簡単な言葉で書く

2. **DEV_DOCに前提条件がない**
   - 環境セットアップ手順を必ず含める

3. **データの永続化方法が説明されていない**
   - ボリュームの場所と管理方法を記載

4. **資格情報の場所が不明確**
   - secretsディレクトリの場所とファイル名を明確に

5. **コマンドが動作しない**
   - 実際にテストしてから記載する

### 推奨事項

- 実際に動作確認しながらドキュメントを書く
- スクリーンショットや図を追加すると理解しやすい
- トラブルシューティングセクションを充実させる
- 定期的にドキュメントを更新する
