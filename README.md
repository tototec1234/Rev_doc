# Inception

*This project has been created as part of the 42 curriculum by torinoue.*

## プロジェクト概要

Docker を用いた複数サービス（NGINX + WordPress + MariaDB）のコンテナオーケストレーションを学ぶ課題。VM 上で Docker Compose を使用し、TLS 対応の WordPress サイトを構築する。

### 構成図

```
┌─────────────────────────────────────────────────────────────┐
│                        VM (Ubuntu 22.04)                     │
│  ┌───────────────────────────────────────────────────────┐  │
│  │                   Docker Compose                       │  │
│  │  ┌─────────┐    ┌─────────────┐    ┌─────────────┐   │  │
│  │  │  NGINX  │◀───│  WordPress  │◀───│   MariaDB   │   │  │
│  │  │ :443    │    │  php-fpm    │    │   :3306     │   │  │
│  │  │ TLS 1.2+│    │  wp-cli     │    │             │   │  │
│  │  └────┬────┘    └──────┬──────┘    └──────┬──────┘   │  │
│  │       │                │                  │          │  │
│  │       └────────────────┴──────────────────┘          │  │
│  │                 torinoue_network (bridge)             │  │
│  └───────────────────────────────────────────────────────┘  │
│                                                              │
│  Volumes:  /home/torinoue/data/wordpress                     │
│            /home/torinoue/data/mariadb                       │
└─────────────────────────────────────────────────────────────┘
```

---

## 4つの比較（設計判断の根拠）

### 1. Virtual Machine vs Docker

| 観点 | Virtual Machine | Docker Container |
|------|-----------------|------------------|
| 仮想化層 | **ハードウェア層**（Hypervisor） | **アプリケーション層**（コンテナランタイム） |
| OS | 各 VM に完全な OS カーネル | ホスト OS のカーネルを共有 |
| 起動時間 | 数十秒〜数分 | 数秒 |
| リソース効率 | 低（OS 全体をエミュレート） | 高（プロセス分離のみ） |
| 分離レベル | 強（完全な仮想化） | 中（namespace + cgroups） |

**本課題での判断**: Docker コンテナを VM 内で動作させる。課題要件で「VM を使用すること」が指定されているため、ホスト OS → VM → Docker の 3 層構成となる。

> 参考動画: [YouTube — VM vs Docker 対比解説](https://www.youtube.com/watch?v=-NTdH4Y2veI)（→ [クロスリファレンス](dev_docs/references.md#動画)）

### 2. Docker Secrets vs Environment Variables

| 観点 | Docker Secrets | Environment Variables |
|------|----------------|----------------------|
| 用途 | 機密情報（パスワード、API キー等） | 非機密設定値（URL、ユーザー名等） |
| 保存場所 | `/run/secrets/` （tmpfs、メモリ上） | プロセス環境 |
| 可視性 | `docker inspect` で見えない | `docker inspect` で見える |
| git 管理 | `.gitignore` で除外必須 | `.env` として管理可 |

**本課題での判断**:
- Secrets: `db_password`, `db_root_password`, `wp_admin_password`, `wp_editor_password`
- Env: `YOUR_LEARNER_USERNAME`, `DOMAIN_NAME`, `MARIADB_DATABASE`, `MARIADB_USER`, `WP_ADMIN_USER`, `WP_ADMIN_EMAIL`

### 3. Docker Network vs Host Network

| 観点 | Docker Network (bridge) | Host Network |
|------|------------------------|--------------|
| 分離 | コンテナ間で独立したネットワーク | ホストのネットワーク名前空間を直接使用 |
| DNS | Docker 内部 DNS（コンテナ名で解決） | ホストの `/etc/resolv.conf` |
| ポート | 明示的にマッピング（`-p 443:443`） | コンテナがホストのポートを直接占有 |
| セキュリティ | 高（外部から直接アクセス不可） | 低（ホストと同等） |

**本課題での判断**: `torinoue_network` という bridge ネットワークを作成。コンテナ間は名前解決（`mariadb`, `wordpress`）で通信し、外部公開は NGINX の 443 ポートのみ。

### 4. Docker Volumes vs Bind Mounts

| 観点 | Named Volumes | Bind Mounts |
|------|---------------|-------------|
| 管理 | Docker が管理（`docker volume ls`） | ホストのファイルシステム直接 |
| パス指定 | 論理名（`mariadb_data`） | 絶対パス（`/home/user/data`） |
| ポータビリティ | 高（Docker 環境間で移動可） | 低（ホストパスに依存） |
| 初期化 | 空 or イメージからコピー | ホスト側のファイルが優先 |

**本課題での判断**: Named Volumes に `driver_opts` で bind マウントを指定するハイブリッド方式。

> 参考資料: [Qiita — P-man_Brown: Named Volumes + driver_opts](https://qiita.com/P-man_Brown/items/6d6e870acc1720f04486)（→ [クロスリファレンス](dev_docs/references.md#qiita)）
- `mariadb_data` → `/home/torinoue/data/mariadb`
- `wordpress_data` → `/home/torinoue/data/wordpress`

これにより、Docker の Volume 管理機能を活かしつつ、VM 再起動後もデータを永続化。

---

## Resources（一次資料）

> フェーズ・セッションログとの対応は **[dev_docs/references.md](dev_docs/references.md)** を参照（詳細クロスリファレンス）。

### Docker

- [Compose file reference](https://docs.docker.com/reference/compose-file/)
- [Use secrets in Compose](https://docs.docker.com/compose/how-tos/use-secrets/)
- [Volumes in Compose](https://docs.docker.com/reference/compose-file/volumes/)
- [Network in Compose](https://docs.docker.com/compose/how-tos/networking/)
- [Docker Compose CLI Reference](https://docs.docker.com/reference/cli/docker/compose/)

### Alpine Linux

- [Alpine Linux Releases](https://alpinelinux.org/releases/)
- [Alpine Wiki - MariaDB](https://wiki.alpinelinux.org/wiki/MariaDB)
- [Alpine Wiki - Nginx](https://wiki.alpinelinux.org/wiki/Nginx)

### NGINX

- [nginx.org Documentation](https://nginx.org/en/docs/)
- [nginx.org Beginner's Guide](https://nginx.org/en/docs/beginners_guide.html)
- [ngx_http_ssl_module](https://nginx.org/en/docs/http/ngx_http_ssl_module.html)
- [ngx_http_fastcgi_module](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)

### MariaDB

- [mariadb-install-db](https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db)
- [MariaDB Server Documentation](https://mariadb.com/kb/en/documentation/)
- [mariadb-install-db — デフォルト作成アカウント](https://mariadb.com/kb/en/mariadb-install-db/#user-accounts-created-by-default)

### WordPress / PHP

- [WP-CLI Handbook](https://make.wordpress.org/cli/handbook/)
- [wp core install](https://developer.wordpress.org/cli/commands/core/install/)
- [wp user create](https://developer.wordpress.org/cli/commands/user/create/)
- [wp post list](https://developer.wordpress.org/cli/commands/post/list/)

### TLS / セキュリティ

- [RFC 8446 (TLS 1.3)](https://datatracker.ietf.org/doc/html/rfc8446)
- [OpenSSL Documentation](https://www.openssl.org/docs/)

### Makefile

- [GNU Make Manual](https://www.gnu.org/software/make/manual/make.html)

### 環境（VM）

- [VirtualBox User Manual](https://www.virtualbox.org/manual/UserManual.html)

### moby/moby Issues（restart policy）

- [#11065 — Non-fatal signals break restart policies](https://github.com/moby/moby/issues/11065)
- [#26464 — Taking stop-signal into account when docker kill](https://github.com/moby/moby/pull/26464)
- [#41302 — Signal breaks unless-stopped restart policy](https://github.com/moby/moby/issues/41302)
- [#47792 — docker kill prevents unless-stopped from starting after reboot](https://github.com/moby/moby/issues/47792)

### 書籍

- [Docker（日本語版）](https://www.oreilly.com/library/view/docker/9784873117768/) — O'Reilly Japan, 2016年8月, 384ページ（紙の本で参照）

### 参考資料（補助）

課題書に明記されていないが参照した資料。一次資料で確認した内容の理解補助として使用。

- [Qiita — P-man_Brown: Named Volumes + driver_opts ハイブリッド方式](https://qiita.com/P-man_Brown/items/6d6e870acc1720f04486)（→ §4 Volumes 設計判断の採用根拠）
- [Qiita — etaroid: Docker secrets 補足 記事1](https://qiita.com/etaroid/items/b1024c7d200a75b992fc)
- [Qiita — etaroid: Docker secrets 補足 記事2](https://qiita.com/etaroid/items/88ec3a0e2d80d7cdf87a)
- [Qiita — etaroid: Docker secrets 補足 記事3](https://qiita.com/etaroid/items/40106f13d47bfcbc2572)
- [YouTube — VM vs Docker 対比解説](https://www.youtube.com/watch?v=-NTdH4Y2veI)（→ §1 VM vs Docker 設計判断の参考）

---

## AI 使用説明

本課題では AI（Claude）を**ペアプログラミングの Navigator** として活用した。

### 使用方針（AI-Navigated Pair Programming with Scaffolding）

- **AI がやったこと**: 概念の解説、設計判断の根拠説明、確認用コマンドの提示、コードのスケルトン提示、レビュー・フィードバック
- **AI がやらなかったこと**: 完成コードの直接生成、ファイルの直接編集（運用ドキュメント・セッションログ除く）

### 学習プロセス

1. 各フェーズで事前クイズ（pre-quiz）を実施し、現状理解を確認
2. AI からヒント・スケルトンを受けて、自分でコードを書く
3. 書いたコードを AI にレビューしてもらい、修正
4. 事後クイズ（post-quiz）で理解を確認

### セッションログ

全学習セッションの記録は `session_logs/` ディレクトリに保存。Spike 記録・PoC 記録も各セッションログに含まれる。

---

## 関連ドキュメント

- [USER_DOC.md](USER_DOC.md) - ユーザー向け操作ガイド
- [DEV_DOC.md](DEV_DOC.md) - 開発者向け技術ドキュメント
- [dev_docs/phase_plan.md](dev_docs/phase_plan.md) - 学習計画・進捗管理
- [dev_docs/references.md](dev_docs/references.md) - 一次資料・参考資料 クロスリファレンス（フェーズ・セッション対応）
