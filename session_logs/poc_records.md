# PoC 記録集約

> 全セッションログから PoC 記録を横断収集したドキュメント。
> 各 PoC の詳細は元のセッションログ `session_logs/NNNN_session_log_inception.md` を参照。

---

## 目次

| セッション | PoC テーマ | 判定 |
|-----------|-----------|------|
| [#0005](#セッション-0005) | MariaDB Dockerfile ビルドテスト | 成功 |
| [#0006](#セッション-0006) | entrypoint.sh 全フロー動作確認 | 成功 |
| [#0010](#セッション-0010) | TLS・443 疎通 | 成功 |
| [#0011](#セッション-0011) | 静的ファイル HTTP 200 配信 | 成功 |
| [#0020](#セッション-0020) | DB 接続（タスク 3-5） | 成功 |
| [#0021](#セッション-0021) | 3 コンテナ + ブラウザ（タスク 3-6） | 成功 |
| [#0025](#セッション-0025) | 校舎 VirtualBox 3 コンテナ結合 | 成功 |
| [#0031](#セッション-0031) | Vagrant box 起動 / peer 構成再現 | 失敗 |
| [#0032](#セッション-0032) | systemd 自動起動 | 成功 |
| [#0033](#セッション-0033) | `latest` タグ排除 | 成功 |
| [#0036](#セッション-0036) | ExecStartPre 方式 / restart 再現 | 成功/失敗 |

---

## セッション #0005

### PoC: MariaDB Dockerfile (Alpine 3.21) ビルドテスト
- **目的**: 自分の Dockerfile がビルドでき、想定構成になるか検証
- **手順**: ダミー `entrypoint.sh` / `my.cnf` → `docker build` → イメージ内で `mariadbd --version`、権限・設定ファイル位置確認
- **結果**: ビルド成功、mariadbd 11.4.8、ディレクトリ `mysql:mysql`、設定配置OK
- **判定**: **成功**

---

## セッション #0006

### PoC: entrypoint.sh 全フロー動作確認（タスク1-7）
- **目的**: entrypoint.sh の5段階初期化が完遂するか
- **手順**: 環境変数付き `docker run` → `docker logs` / `mariadb-admin ping` / `mariadb` でDB・ユーザ確認
- **結果**: install-db・一時起動・本番起動（PID1・0.0.0.0:3306）まで期待通り
- **判定**: **成功**

---

## セッション #0010

### PoC: 方針 A による TLS・443 疎通（2026-04-03、VM 内）
- **目的**: `nginx-test:task2-5` をユーザ定義ネット上で起動し、TLS・443 を `curl` で確認
- **手順**: `inception-test-net` 作成 → `wordpress` スタブ＋`nginx` コンテナ起動 → `curl --insecure --verbose https://127.0.0.1:443/`
- **結果**: TLSv1.3 ネゴシエーション、自己署名CN確認、HTTP 502 Bad Gateway（`fastcgi_pass` 先に PHP なしのため想定内）
- **判定**: **成功**（主目的の TLS・443 は達成。502はタスク2-6以降の範囲）

---

## セッション #0011

### PoC: NGINX による静的ファイル HTTP 200 配信（2026-04-04、VM 内）
- **目的**: `nginx-test:task26` で MariaDB と共存し、静的ファイルを TLS 経由で 200 返却できるか
- **手順**: ビルド → 3台を `inception-test-net` へ → `index.html` 手動作成 → `curl` で `https://127.0.0.1/index.html`
- **結果**: TLSv1.3、HTTP 200 OK、`<h1>hello</h1>`
- **判定**: **成功**（タスク2-6の主目的達成）

---

## セッション #0020

### PoC: タスク 3-5 合格基準（DB 接続）
- **目的**: `wp-config` 経由で MariaDB に接続し、WP テーブルが作成されていることを確認
- **手順**: 2 コンテナ起動後 `docker exec wordpress wp --allow-root --path=/var/www/html db check`
- **結果**: 全テーブル `OK`、`Success: Database checked.`
- **判定**: **成功**

---

## セッション #0021

### PoC: タスク 3-6 合格基準（3 コンテナ + ブラウザ）
- **目的**: NGINX→TLS→FastCGI→表示、ブラウザで確認
- **手順**: 3 コンテナ起動 → Mac で `https://toruinoue.42.fr/`、DBは `wp db check`
- **結果**: WP トップ表示、証明書ビューアで自己署名を確認
- **判定**: **成功**

---

## セッション #0025

### PoC: 校舎 VirtualBox 環境での 3 コンテナ結合テスト
- **目的**: 校舎 VBox（Vagrant なし）で MariaDB+WordPress+NGINX が動くか
- **手順**: VBox VM 作成→Docker/Compose 導入→共有 `docker compose up --build`→VM 内 `curl -k`、DB は `wp db check`
- **結果**: HTML 正常、ユーザ作成成功、全テーブル OK
- **判定**: **成功**（ブラウザは /etc/hosts 制約で VM 内のみ）

---

## セッション #0031

### PoC 1: `bento/debian-12` Vagrant box を校舎 iMac で起動
- **目的**: Debian 12 VM を Vagrant で再構築（restart 検証の前提）
- **手順**: `bento/debian-12`、VBox 2GB/2CPU、Docker apt 導入、`vagrant up`
- **結果**: VM は GUI 起動するが **Vagrant が poweroff と誤検知**し自動構成不可
- **判定**: **失敗**（Vagrant 路線断念）

### PoC 2: peer の「校舎成功」Ubuntu 構成を再現
- **目的**: 自分の構成の問題か環境の問題か切り分け
- **手順**: peer 版 Vagrantfile + init.sh を配置し `vagrant destroy -f && vagrant up`
- **結果**: **同じ poweroff 誤検知**、GUI ではログインまで成功
- **判定**: **失敗**（構成の瑕疵はなく、校舎 iMac 特有の Vagrant+VBox 不具合と確定）

---

## セッション #0032

### PoC: 待機スクリプト + systemd サービスによる自動起動
- **目的**: 共有フォルダマウント完了後に `docker compose up -d` するか（VM 再起動時）
- **手順**: `/usr/local/bin/inception-start.sh`（`/vagrant/srcs` ポーリング）+ `inception.service`、VM 再起動
- **結果**: `docker ps` で nginx / wordpress / mariadb すべて **Up**
- **判定**: **成功**

---

## セッション #0033

### PoC: `image:` 明示による `latest` タグ排除
- **目的**: `image: <service>:42` で build 時の `latest` を上書き・排除できるか
- **手順**: `docker-compose.yml` に `image:` 3行 → `down`、旧 `latest` 削除 → `up -d --build` → `docker image ls` / `grep latest`
- **結果**: `latest` 相当の行が出ない（空）
- **判定**: **成功**

---

## セッション #0036

### PoC 1: `ExecStartPre` + `mountpoint -q` + 絶対パス `-f` 方式（案 Y'）
- **目的**: 共有フォルダ mount 待ち＋`WorkingDirectory` 回避で冷スタートから `docker compose up -d` を成立
- **手順**: `inception.service`（`After=vboxadd...`、`ExecStartPre` で `/media/sf_inception` を最大60秒待機）→ `enable` → `reboot`
- **結果**: `systemctl status` で ExecStartPre/ExecStart 成功、**3 コンテナ Up**
- **判定**: **成功**

### PoC 2: `restart: always` の再現テスト
- **目的**: #0030 と同系の `restart` が Ubuntu 22.04 + VBox でも出るか再確認
- **手順**: `docker kill mariadb` または `alpine` + `docker kill` → `docker inspect` で RestartCount/State
- **結果（当時）**: 両方 RestartCount=0, exited（「不発再現」）
- **判定**: **当時: 失敗（再現）**
- **後日訂正（#0037）**: `docker kill` は手動停止扱いで restart policy 不発が**仕様**。`sudo kill -9 <PID>` なら再起動。課題上の「クラッシュ再起動」は整理済み

---

## PoC なしセッション

| セッション | 備考 |
|-----------|------|
| #0007 | #0006 参照の記載のみ |
| #0008 | なし |
| #0009 | なし |
| #0019 | なし |
| #0022 | なし |
| #0024 | なし |
| #0026 | なし |
| #0027 | なし |
| #0028 | なし |
| #0029 | なし |
| #0030 | なし |
| #0037 | 新規なし（Spike2 が実質 PoC 相当） |

---

## 統計

| 項目 | 件数 |
|------|------|
| PoC 総数 | 14 |
| 成功 | 11 |
| 失敗 | 3（#0031×2, #0036 PoC2 当時） |

※ #0036 PoC2 は後日訂正で「`docker kill` 仕様の解釈修正」あり。
