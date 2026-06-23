# Chapter VI: Readme Requirements

## 課題書

README.mdファイルは、Gitリポジトリのルートに提供する必要があります。

*原文: A README.md file must be provided at the root of your Git repository.*

その目的は、プロジェクトに慣れていない人（同僚、スタッフ、採用担当者など）が、プロジェクトが何であるか、それを実行する方法、トピックに関する詳細情報を見つける場所をすばやく理解できるようにすることです。

*原文: Its purpose is to allow anyone unfamiliar with the project (peers, staff, recruiters, etc.) to quickly understand what the project is about, how to run it, and where to find more information on the topic.*

README.mdには、少なくとも以下を含める必要があります：

*原文: The README.md must include at least:*

- 最初の行は斜体で、次のように記述する必要があります：This project has been created as part of the 42 curriculum by `<login1>[, <login2>[, <login3>[...]]]`。

  *原文: The very first line must be italicized and read: This project has been created as part of the 42 curriculum by `<login1>[, <login2>[, <login3>[...]]].*

- プロジェクトを明確に提示する「Description」セクション。目標と簡単な概要を含みます。

  *原文: A "Description" section that clearly presents the project, including its goal and a brief overview.*

- コンパイル、インストール、および/または実行に関する関連情報を含む「Instructions」セクション。

  *原文: An "Instructions" section containing any relevant information about compilation, installation, and/or execution.*

- トピックに関連する古典的な参照（ドキュメント、記事、チュートリアルなど）をリストし、AIの使用方法の説明を含む「Resources」セクション — どのタスクとプロジェクトのどの部分に使用されたかを指定します。

  *原文: A "Resources" section listing classic references related to the topic (documentation, articles, tutorials, etc.), as well as a description of how AI was used — specifying for which tasks and which parts of the project.*

→ プロジェクトによっては、追加のセクションが必要な場合があります（例：使用例、機能リスト、技術的な選択など）。

*原文: → Additional sections may be required depending on the project (e.g., usage examples, feature list, technical choices, etc.).*

必要な追加は、以下に明示的にリストされます。

*原文: Any required additions will be explicitly listed below.*

- プロジェクトの説明セクションでは、Dockerの使用とプロジェクトに含まれるソースについても説明する必要があります。

  *原文: A Project description section must also explain the use of Docker and the sources included in the project.*

- 主な設計選択、および以下の比較を示す必要があります：

  *原文: It must indicate the main design choices, as well as a comparison between:*

  - 仮想マシン vs Docker

    *原文: Virtual Machines vs Docker*

  - Secrets vs 環境変数

    *原文: Secrets vs Environment Variables*

  - Docker Network vs Host Network

    *原文: Docker Network vs Host Network*

  - Docker Volumes vs Bind Mounts

    *原文: Docker Volumes vs Bind Mounts*

READMEは英語で記述する必要があります。

*原文: Your README must be written in English.*

---

## 実装のヒント

### README.mdの構造例

```markdown
*This project has been created as part of the 42 curriculum by login.*

# Inception

## Description

This project aims to set up a small infrastructure using Docker Compose, 
consisting of NGINX, WordPress with php-fpm, and MariaDB.

## Instructions

### Prerequisites
- Docker
- Docker Compose
- Make

### Installation
1. Clone the repository
2. Set up your `.env` file in `srcs/`
3. Create secrets in `secrets/` directory
4. Run `make`

### Usage
- `make` or `make build` - Build the images
- `make up` - Start the containers
- `make down` - Stop the containers
- `make clean` - Remove containers and volumes

## Resources

### Documentation
- [Docker Documentation](https://docs.docker.com/)
- [Docker Compose Documentation](https://docs.docker.com/compose/)
- [NGINX Documentation](https://nginx.org/en/docs/)
- [WordPress Documentation](https://wordpress.org/support/)
- [MariaDB Documentation](https://mariadb.com/kb/en/documentation/)

### AI Usage
- Used ChatGPT to understand Docker networking concepts
- Used GitHub Copilot for Dockerfile syntax suggestions
- Used AI to generate initial docker-compose.yml structure

## Project Description

### Docker Usage
This project uses Docker to containerize three services:
- NGINX: Web server and reverse proxy
- WordPress: CMS with php-fpm
- MariaDB: Database server

### Design Choices

#### Virtual Machines vs Docker
- **Virtual Machines**: Full OS, heavy, slow startup, high resource usage
- **Docker**: Lightweight, fast startup, efficient resource usage, process isolation

#### Secrets vs Environment Variables
- **Secrets**: Encrypted at rest, suitable for sensitive data (passwords, API keys)
- **Environment Variables**: Plain text, suitable for non-sensitive configuration

#### Docker Network vs Host Network
- **Docker Network**: Isolated, secure, better for multi-container applications
- **Host Network**: Direct host access, less secure, breaks container isolation

#### Docker Volumes vs Bind Mounts
- **Docker Volumes**: Managed by Docker, portable, better for production
- **Bind Mounts**: Direct host path, less portable, better for development
```

### 各セクションの書き方

#### 1. 最初の行（斜体）

```markdown
*This project has been created as part of the 42 curriculum by torinoue.*
```

#### 2. Descriptionセクション

- プロジェクトの目的を明確に
- 何を作るのか、なぜ作るのか
- 使用技術の簡単な説明

#### 3. Instructionsセクション

- 前提条件（Prerequisites）
- インストール手順
- 実行方法
- Makefileコマンドの説明

#### 4. Resourcesセクション

- 公式ドキュメントへのリンク
- 参考にした記事やチュートリアル
- AIの使用箇所を具体的に記載

#### 5. Project Descriptionセクション

- Dockerの使用理由
- 各サービスの役割
- アーキテクチャの説明

#### 6. 比較セクション

各比較について、以下の観点で説明：

- **Virtual Machines vs Docker**
  - リソース使用量
  - 起動時間
  - 分離レベル
  - 用途

- **Secrets vs Environment Variables**
  - セキュリティ
  - 使用場面
  - 管理方法

- **Docker Network vs Host Network**
  - セキュリティ
  - パフォーマンス
  - 分離性

- **Docker Volumes vs Bind Mounts**
  - 移植性
  - パフォーマンス
  - 管理のしやすさ

### AI使用の記載例

```markdown
### AI Usage

- **ChatGPT**: Used to understand Docker networking concepts and troubleshoot connection issues between containers
- **GitHub Copilot**: Assisted in writing Dockerfile syntax and docker-compose.yml structure
- **Claude**: Helped generate initial NGINX configuration for WordPress reverse proxy
- **AI Tools**: Used for translating error messages and understanding MariaDB initialization scripts
```

重要なのは、**どの部分でAIを使ったか具体的に記載すること**。

---

## レビュー対策

### チェックリスト

- [ ] 最初の行が斜体で正しい形式になっている
- [ ] Descriptionセクションが存在し、プロジェクトの目的が明確
- [ ] Instructionsセクションに前提条件、インストール、実行方法が記載されている
- [ ] ResourcesセクションにドキュメントリンクとAI使用箇所が記載されている
- [ ] Project DescriptionセクションでDockerの使用が説明されている
- [ ] 4つの比較（VM vs Docker、Secrets vs Env、Network、Volumes）がすべて記載されている
- [ ] すべて英語で記述されている
- [ ] マークダウンのフォーマットが正しい

### よくある質問と回答

1. **Q: AIの使用箇所はどこまで詳しく書くべきか？**
   - A: どのタスク（例：Dockerfile作成、設定ファイル作成）でどのAIツールを使ったかを具体的に。ただし、コード全体をコピペした場合は失敗。

2. **Q: 比較セクションはどの程度詳しく書くべきか？**
   - A: 各比較について、少なくとも2-3文で違いを説明。実装での選択理由も含めると良い。

3. **Q: 日本語で書いても良いか？**
   - A: いいえ。READMEは英語で記述する必要があります。

### 評価時の注意点

1. **内容の正確性**
   - 技術的な説明が正しいか
   - 比較が適切か
   - 手順が実際に動作するか

2. **完全性**
   - 必須セクションがすべて含まれているか
   - 4つの比較がすべて記載されているか

3. **可読性**
   - マークダウンのフォーマットが正しいか
   - セクションが適切に分かれているか
   - リンクが機能するか

### よくある失敗パターン

1. **最初の行が斜体になっていない**
   ```markdown
   # 間違い
   This project has been created...
   
   # 正しい
   *This project has been created...*
   ```

2. **比較セクションが不完全**
   - 4つすべてを記載する必要がある
   - 表面的な説明ではなく、実装での選択理由も含める

3. **AI使用箇所が曖昧**
   - 「AIを使った」だけでは不十分
   - 具体的にどの部分で使ったかを記載

4. **英語の誤り**
   - スペルチェック
   - 文法チェック
   - 技術用語の正確性

### 推奨ツール

- **Markdown Linter**: フォーマットチェック
- **Grammarly**: 英語の文法チェック
- **Spell Checker**: スペルチェック

### テンプレート活用

上記の構造例をテンプレートとして使用し、自分のプロジェクトに合わせてカスタマイズすることを推奨します。
