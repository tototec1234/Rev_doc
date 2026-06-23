# セッションログ #0033

> 日付: 2026-04-21
> セッション種別: タスク 0-7（Docker イメージの `latest` タグ排除・Dockerfile build 検証）
> 対応フェーズ: 0（横断的タスク）
> 実施環境: **校舎 iMac + VirtualBox VM（`torinoue@torinoue-VirtualBox`）**、作業ディレクトリ `/media/sf_inception/srcs`（VirtualBox 共有フォルダ経由）
> 開始: 2026-04-21 15:45
> 終了: 2026-04-21 16:22
> 実作業時間: 0.5h
> 計画時間: -（計画外の横断的タスク・42 評価シート要件対応）

## このセッションで完了したこと

### Docker イメージのタグ方針を 42 評価準拠に修正

- **問題**: `docker compose build` のデフォルト挙動で `srcs-mariadb:latest` / `srcs-nginx:latest` / `srcs-wordpress:latest` が生成されていた。42 Inception 評価シート「No `latest` tag. Container names must be the same as their service name.」に違反
- **方針決定**: タグを `:42` に統一（サービス名=イメージ名ルール遵守、DockerHub 公式イメージとタグで区別）
- **修正**: `srcs/docker-compose.yml` の 3 サービスに `image:` を明示追記
  - `image: mariadb:42`
  - `image: wordpress:42`
  - `image: nginx:42`
- **検証完了**: 再 build 後、`docker images` 一覧に `latest` タグが消滅、3 サービスすべて `:42` タグで稼働

### pull / build 由来の判定方法を確立

- `docker image inspect --format '{{.RepoDigests}}'` の有無で DockerHub pull / ローカル build を判定する手法を確認
- `alpine:3.21` は DockerHub pull（FROM ベースのため必須・正常）
- `srcs-*` はすべてローカル build（Dockerfile 優先が担保されている）ことを digest 空配列で確認

## 実施環境の詳細

- **OS**: Debian 12（VirtualBox ゲスト）
- **ホスト**: 校舎 iMac（macOS）
- **Docker**: Docker Desktop / containerd image store モード（`docker images` 列が `DISK USAGE / CONTENT SIZE / EXTRA` の新形式）
- **共有フォルダ**: `/media/sf_inception`（VirtualBox Guest Additions 経由）
- **プロンプト例**: `torinoue@torinoue-VirtualBox:/media/sf_inception/srcs$`

## Spike 記録

### Spike 1: `docker images` に CREATED 列が出ない件

**コマンド**:

```bash
docker images
```

**結果**:

```
IMAGE                   ID             DISK USAGE   CONTENT SIZE   EXTRA
alpine:3.21             2607caa98058       7.83MB             0B
srcs-mariadb:latest     f474574514a5        241MB             0B
...
```

**解説**:
- Docker Desktop / containerd image store モードの新表示形式
- 従来の `CREATED` 列ではなく `DISK USAGE / CONTENT SIZE / EXTRA` が出る仕様
- **バグではない**。`--format` で明示指定すれば `CreatedAt` を取り出せる

### Spike 2: pull / build 判定（RepoDigests の有無）

**コマンド**:

```bash
for img in alpine:3.21 srcs-mariadb:latest srcs-nginx:latest srcs-wordpress:latest; do
  echo "=== $img ==="
  docker image inspect "$img" \
    --format 'Created={{.Created}} | RepoDigests={{.RepoDigests}}'
done
```

**結果**:

```
=== alpine:3.21 ===
Created=2026-04-16T23:53:15Z | RepoDigests=[alpine@sha256:48b0309c...]
=== srcs-mariadb:latest ===
Created=2026-04-20T16:41:20+09:00 | RepoDigests=[]
=== srcs-nginx:latest ===
Created=2026-04-20T16:41:20+09:00 | RepoDigests=[]
=== srcs-wordpress:latest ===
Created=2026-04-20T16:41:23+09:00 | RepoDigests=[]
```

**解説**:
- `RepoDigests` に `sha256:...` があれば DockerHub から pull された証拠
- 空配列 `[]` ならローカル build のみ（push 履歴なし）
- `alpine:3.21` は FROM ベースのため pull が必須（避けられない）
- `srcs-*` 3 サービスはすべてローカル build で、Dockerfile 設定が優先されていることを確認
- 一次資料: https://docs.docker.com/reference/cli/docker/image/inspect/

### Spike 3: レイヤー履歴から build 方法を確認

**コマンド**:

```bash
docker history srcs-mariadb:latest --no-trunc
```

**結果**: 全レイヤーの COMMENT 列が `buildkit.dockerfile.v0`

**解説**:
- BuildKit（`docker compose build` の裏で使われる）によって Dockerfile から build された痕跡
- DockerHub から pull した場合は COMMENT が空か別の値になる

## PoC 記録

### PoC 1: `image:` 明示による `latest` タグ排除

**目的**: `docker-compose.yml` に `image: <service>:42` を追記することで、build 時に自動生成される `latest` タグを上書きできるか検証

**手順**:

```bash
# 1. docker-compose.yml 編集（vim、image: 行を 3 サービスに追加）
vim srcs/docker-compose.yml

# 2. 旧 latest タグを削除してから再 build
docker compose down
docker image rm srcs-mariadb:latest srcs-nginx:latest srcs-wordpress:latest
docker compose up -d --build

# 3. タグ確認
docker image ls --format 'table {{.Repository}}\t{{.Tag}}\t{{.CreatedAt}}'
```

**結果**:
2

```bash
docker images --format '{{.Repository}}:{{.Tag}}' | grep -i latest
# → 空出力
```

**判定**: **成功**。`latest` タグが完全に排除され、サービス名=イメージ名の 42 評価要件を満たした

## 使えるエイリアス・コマンドメモ

日常的に使える確認コマンドを alias 化しておくと便利:

```bash
# CREATED 付きイメージ一覧（新表示形式に CREATED がない問題への対策）
alias dim='docker image ls --format "table {{.Repository}}\t{{.Tag}}\t{{.ID}}\t{{.CreatedAt}}\t{{.Size}}"'

# pull / build 判定用ワンライナー（RepoDigests の有無で見分ける）
alias dimcheck='docker image ls -q | xargs -I{} docker image inspect {} --format "{{.RepoTags}} | RepoDigests={{.RepoDigests}}"'

# latest タグが残っていないかチェック
alias dimlatest='docker images --format "{{.Repository}}:{{.Tag}}" | grep -i latest || echo "no latest tag (OK)"'

# 稼働中コンテナとイメージの対応
alias dps='docker ps --format "table {{.Names}}\t{{.Image}}\t{{.Status}}"'
```

- 恒久化したい場合は `~/.bashrc` または `~/.zshrc` に追記
- **注意**: VM 内の `/home/vagrant` と校舎 `/home/torinoue` で使い分け。共有フォルダ越しのファイルには置かない（実行効率・編集権限の観点）

## 設計上の注意（将来の自分へ）

### 罠 1: `image:` と `build:` の併記時の挙動

- `docker compose build` / `docker compose up --build` → `build:` で build して `image:` のタグを付与
- `docker compose pull` → `image:` を DockerHub から取りに行く（`mariadb:42` は存在せず失敗）
- **評価時は `make` の裏で `--build` 付き up を使うのが安全**

### 罠 2: 公式 `mariadb` / `nginx` / `wordpress` イメージとの名前衝突

- ローカルでは `:42` タグ指定で衝突回避できている（公式は `latest` などの別タグ）
- `docker pull mariadb`（タグ省略＝`latest`）を実行しても、ローカルの `mariadb:42` は上書きされない（タグが違うため）
- 実害なし。ただし概念として理解しておく

### 罠 3: ベースイメージ pull は避けられない

- `FROM alpine:3.21` がある以上、alpine は DockerHub から pull される
- これは正常。完全再現性を求めるなら digest 固定（`FROM alpine:3.21@sha256:...`）の手もあるが、**42 Inception では tag 固定で十分**（`3.21` は penultimate stable）
- 一次資料: https://docs.docker.com/reference/dockerfile/#from

## 現在のファイル状態

- **編集**: `srcs/docker-compose.yml`（3 サービスに `image: <service>:42` 追記、計 3 行追加）
- **新規作成**: `session_logs/0033_session_log_inception.md`（本ログ）
- **VM 内で再生成されたイメージ**: `mariadb:42`, `nginx:42`, `wordpress:42`（`srcs-*:latest` は削除済み）

## 次のセッションでやること

- `phase_plan.md` にタスク 0-7 を完了済みとして追記（実動 0.5h）
- `inception_progress_snapshot.md` B4 フェーズ 0 に行追加
- タスク 0-5（VBoxManage + Debian 12 ISO 手動構築）の継続
- git commit 候補: `srcs/docker-compose.yml`（image タグ追加）、`session_logs/0033_session_log_inception.md`

## 持ち越し事項（次チャットの AI への引き継ぎ）

### 未反映の内容

- **タスク 0-7「Docker イメージの `latest` タグ排除・Dockerfile build 検証」を新規追加**: 計画時間なし、実動 0.5h、完了
- 本セッションの実動 0.5h は `inception_progress_snapshot.md` B4 フェーズ 0 に**未転記**
- `phase_plan.md` の「完了済み」に**未追記**

### 理由

ドライバーの指示により、`phase_plan.md` / `inception_progress_snapshot.md` の更新は**校舎で行う**運用。本セッションは校舎だが、時間制約のため進捗ドキュメントの更新は次セッションに持ち越し。

### 次チャット（進捗ドキュメント更新時）でやること

1. `phase_plan.md` の「完了済み」にタスク 0-7 を追加:
   ```
   - [x] タスク 0-7: Docker イメージの `latest` タグ排除・Dockerfile build 検証（実動 0.5h）→ `session_logs/0033_session_log_inception.md`
   ```
2. `inception_progress_snapshot.md` B4 フェーズ 0 にタスク 0-7 の行を追加
3. B1・B2 の再計算（タスク BAC 増分を反映）
