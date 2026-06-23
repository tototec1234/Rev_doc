# 参考資料・一次資料 クロスリファレンス

> 最終更新: 2026-04-25
>
> [README.md](../README.md)・[DEV_DOC.md](../DEV_DOC.md)・[USER_DOC.md](../USER_DOC.md) の Resources セクションと相互リンク。
> フェーズ・設計判断・セッションログとの対応関係を一覧できるようにする。
> 技術カテゴリ別の詳細は [README.md §Resources](../README.md#resources一次資料) を正とし、このドキュメントはクロスリファレンスとして補完する。

---

## 書籍

| タイトル | 著者 | 出版社・年 | 対応フェーズ | リンク |
|---------|------|-----------|------------|--------|
| Docker（日本語版）| 〔著者名： Adrian Mouat, Sky株式会社 玉川 竜司〕 | O'Reilly Japan, 2016年8月, 384ページ | Phase 0〜4 全般 | [O'Reilly ページ](https://www.oreilly.com/library/view/docker/9784873117768/)（紙の本で参照） |

---

## 動画

| 内容 | URL | 対応フェーズ | 対応設計判断 |
|-----|-----|------------|------------|
| VM vs Docker の対比解説 | [YouTube](https://www.youtube.com/watch?v=-NTdH4Y2veI) | Phase 0（概念理解） | [README.md §1 VM vs Docker](../README.md#1-virtual-machine-vs-docker) |

---

## フェーズ別クロスリファレンス

| フェーズ | 主要一次資料 | 補助資料 | 代表セッションログ |
|---------|------------|---------|----------------|
| Phase 0: 横断・環境構築 | [Alpine Releases](https://alpinelinux.org/releases/)、[Compose file ref](https://docs.docker.com/reference/compose-file/) | [YouTube: VM vs Docker](#動画)、書籍全般 | [#0000](0000_session_log_inception.md) |
| Phase 1: MariaDB | [Alpine Wiki - MariaDB](https://wiki.alpinelinux.org/wiki/MariaDB)、[mariadb-install-db](https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db)、[デフォルトアカウント](https://mariadb.com/kb/en/mariadb-install-db/#user-accounts-created-by-default) | 書籍 | [#0001](0001_session_log_inception.md)〜[#0005](0005_session_log_inception.md) |
| Phase 2: NGINX | [nginx.org](https://nginx.org/en/docs/)、[ngx_http_ssl_module](https://nginx.org/en/docs/http/ngx_http_ssl_module.html)、[ngx_http_fastcgi_module](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html)、[RFC 8446](https://datatracker.ietf.org/doc/html/rfc8446) | [Beginner's Guide](https://nginx.org/en/docs/beginners_guide.html)、[OpenSSL](https://www.openssl.org/docs/) | [#0008](0008_session_log_inception.md)〜[#0011](0011_session_log_inception.md) |
| Phase 3: WordPress | [WP-CLI Handbook](https://make.wordpress.org/cli/handbook/)、[wp core install](https://developer.wordpress.org/cli/commands/core/install/)、[wp user create](https://developer.wordpress.org/cli/commands/user/create/)、[wp post list](https://developer.wordpress.org/cli/commands/post/list/) | — | [#0015](0015_session_log_inception.md)〜 |
| Phase 4: Compose + Secrets | [Compose file ref](https://docs.docker.com/reference/compose-file/)、[Use secrets](https://docs.docker.com/compose/how-tos/use-secrets/)、[Volumes](https://docs.docker.com/reference/compose-file/volumes/)、[Networking](https://docs.docker.com/compose/how-tos/networking/) | [Qiita P-man_Brown: driver_opts方式](https://qiita.com/P-man_Brown/items/6d6e870acc1720f04486)、[etaroid Qiita 3件](#qiita) | [#0022](0022_session_log_inception.md)、[#0030](0030_session_log_inception.md) |
| Phase 4〜5: restart policy | [moby/moby Issues](#mobymoby-issuesrestart-policy) | — | [#0036](0036_session_log_inception.md)、[#0037](0037_session_log_inception.md) |
| Phase 5: Makefile | [GNU Make Manual](https://www.gnu.org/software/make/manual/make.html)、[Compose CLI](https://docs.docker.com/reference/cli/docker/compose/) | — | [#0039](0039_session_log_inception.md) |
| Phase 7: 校舎環境移植 | [VirtualBox User Manual](https://www.virtualbox.org/manual/UserManual.html) | — | [#0040](0040_session_log_inception.md) |

---

## 技術カテゴリ別 一次資料（詳細版）

> 基本リストは [README.md §Resources](../README.md#resources一次資料)。
> ここにはREADMEに掲載しきれない補足URLも含む。

### Docker Compose

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| Compose file reference | [docs.docker.com](https://docs.docker.com/reference/compose-file/) | Phase 0・4・5 全般 |
| Use secrets in Compose | [docs.docker.com](https://docs.docker.com/compose/how-tos/use-secrets/) | Phase 4 secrets実装 |
| Volumes in Compose | [docs.docker.com](https://docs.docker.com/reference/compose-file/volumes/) | Phase 4 Volumes設計 |
| Network in Compose | [docs.docker.com](https://docs.docker.com/compose/how-tos/networking/) | Phase 4 ネットワーク |
| healthcheck（調査済み・不採用） | [docs.docker.com](https://docs.docker.com/reference/compose-file/services/#healthcheck) | Phase 4 — `depends_on` + アプリ待機で代替 |
| Volumes — Populate a volume using a container | [docs.docker.com](https://docs.docker.com/engine/storage/volumes/#populate-a-volume-using-a-container) | Phase 4 初期化挙動 |
| Docker Compose CLI Reference | [docs.docker.com](https://docs.docker.com/reference/cli/docker/compose/) | Phase 5 Makefile |
| docker image inspect | [docs.docker.com](https://docs.docker.com/reference/cli/docker/image/inspect/) | デバッグ全般 |
| Dockerfile FROM | [docs.docker.com](https://docs.docker.com/reference/dockerfile/#from) | Phase 1〜3 全般 |
| docker build --network | [docs.docker.com](https://docs.docker.com/reference/cli/docker/buildx/build/#network) | ビルド時 DNS 切り分け |

### Alpine Linux

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| Alpine Linux Releases | [alpinelinux.org](https://alpinelinux.org/releases/) | ベースイメージ選定 |
| Alpine Wiki - MariaDB | [wiki.alpinelinux.org](https://wiki.alpinelinux.org/wiki/MariaDB) | Phase 1 MariaDB |
| Alpine Wiki - Nginx | [wiki.alpinelinux.org](https://wiki.alpinelinux.org/wiki/Nginx) | Phase 2 NGINX |

### NGINX

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| nginx.org Documentation | [nginx.org](https://nginx.org/en/docs/) | Phase 2 全般 |
| Beginner's Guide | [nginx.org](https://nginx.org/en/docs/beginners_guide.html) | Phase 2 基礎理解 |
| ngx_http_ssl_module | [nginx.org](https://nginx.org/en/docs/http/ngx_http_ssl_module.html) | TLS設定（`ssl_protocols` 等） |
| ngx_http_fastcgi_module | [nginx.org](https://nginx.org/en/docs/http/ngx_http_fastcgi_module.html) | FastCGI pass 設定 |

### MariaDB

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| mariadb-install-db | [mariadb.com](https://mariadb.com/docs/server/clients-and-utilities/deployment-tools/mariadb-install-db) | Phase 1 DB初期化 |
| MariaDB Server Documentation | [mariadb.com](https://mariadb.com/kb/en/documentation/) | Phase 1 全般 |
| デフォルト作成アカウント | [mariadb.com](https://mariadb.com/kb/en/mariadb-install-db/#user-accounts-created-by-default) | Phase 1 セキュリティ設計 |

### WordPress / PHP

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| WP-CLI Handbook | [make.wordpress.org](https://make.wordpress.org/cli/handbook/) | Phase 3 全般 |
| wp core install | [developer.wordpress.org](https://developer.wordpress.org/cli/commands/core/install/) | Phase 3 WP初期化 |
| wp user create | [developer.wordpress.org](https://developer.wordpress.org/cli/commands/user/create/) | Phase 3 ユーザー作成 |
| wp post list | [developer.wordpress.org](https://developer.wordpress.org/cli/commands/post/list/) | Phase 3 動作確認 |

### TLS / セキュリティ

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| RFC 8446 (TLS 1.3) | [datatracker.ietf.org](https://datatracker.ietf.org/doc/html/rfc8446) | Phase 2 TLS設定 |
| OpenSSL Documentation | [openssl.org](https://www.openssl.org/docs/) | Phase 2 自己署名証明書 |

### Makefile

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| GNU Make Manual | [gnu.org](https://www.gnu.org/software/make/manual/make.html) | Phase 5 |

### 環境（VM）

| ドキュメント | URL | 対応タスク |
|------------|-----|----------|
| VirtualBox User Manual | [virtualbox.org](https://www.virtualbox.org/manual/UserManual.html) | Phase 7 校舎環境移植 |

### moby/moby Issues（restart policy）

`restart: unless-stopped` と SIGTERM/SIGKILL の挙動に関する公式 Issue・PR。
Phase 4〜5 の restart policy 設計判断の根拠。
関連セッションログ: [#0030](0030_session_log_inception.md)・[#0036](0036_session_log_inception.md)・[#0037](0037_session_log_inception.md)

| Issue / PR | URL | 内容 |
|-----------|-----|------|
| #11065 | [github.com/moby/moby](https://github.com/moby/moby/issues/11065) | Non-fatal signals break restart policies（2015 起票） |
| #26464 | [github.com/moby/moby](https://github.com/moby/moby/pull/26464) | Taking stop-signal into account when docker kill（1.13.0 マージ） |
| #41302 | [github.com/moby/moby](https://github.com/moby/moby/issues/41302) | Signal breaks unless-stopped restart policy（2020、open） |
| #47792 | [github.com/moby/moby](https://github.com/moby/moby/issues/47792) | docker kill prevents unless-stopped from starting after reboot（2024、open） |

---

## 補助資料（参考）

課題書に明記されていないが参照した資料。一次資料（公式ドキュメント・RFC・GitHub Issue）で確認した内容の理解補助として使用。

### Qiita

| 記事 | 著者 | 用途 | 対応フェーズ・セッション |
|-----|------|------|----------------------|
| [Named Volumes + `driver_opts` ハイブリッド方式](https://qiita.com/P-man_Brown/items/6d6e870acc1720f04486) | P-man_Brown | [README.md §4 Volumes 設計判断](../README.md#4-docker-volumes-vs-bind-mounts) の採用根拠 | Phase 4 |
| [Docker secrets 補足 — 記事1](https://qiita.com/etaroid/items/b1024c7d200a75b992fc) | etaroid | Compose secrets 理解補助 | Phase 4（[#0022](0022_session_log_inception.md)） |
| [Docker secrets 補足 — 記事2](https://qiita.com/etaroid/items/88ec3a0e2d80d7cdf87a) | etaroid | Compose secrets 理解補助 | Phase 4（[#0022](0022_session_log_inception.md)） |
| [Docker secrets 補足 — 記事3](https://qiita.com/etaroid/items/40106f13d47bfcbc2572) | etaroid | Compose secrets 理解補助 | Phase 4（[#0022](0022_session_log_inception.md)） |
