# セッションログ #0035

> 日付: 2026-04-21
> セッション種別: タスク 4-7 事前 Spike（Docker volume vs bind mount 実証）
> 対応フェーズ: 4（4-7 準備）
> 実施環境: **校舎 iMac + VirtualBox VM（`torinoue@torinoue-VirtualBox`）**、作業ディレクトリ `/media/sf_inception`（VirtualBox 共有フォルダ経由）
> 開始: 2026-04-21 23:00
> 終了: 2026-04-21 23:41
> 実作業時間: 0.5h
> 計画時間: -（計画外の事前 Spike・タスク 4-7「ボリューム永続化確認」に向けた挙動理解）

## このセッションで完了したこと

### 目的

subject の「**use volumes**」要件に対して、現行 `srcs/docker-compose.yml` の `named volume + driver_opts(type=none, o=bind, device=/home/torinoue/data/...)` 構成が正しく「volume」として扱われることをコマンドレベルで実証する。レビューで `docker volume ls` を叩かれた際の想定問答も併せて整理する。

### 得られた結論

- **現行構成（named volume + bind driver_opts）は `docker volume ls` に表示される** → subject 要件「use volumes」を満たす
- **直接 bind mount（`- /host/path:/container/path`）だと `docker volume ls` に表示されない** → subject 要件不可
- `/var/lib/docker/volumes/<name>/opts.json` にホスト側 `device` が記録される → volume として登録されていることの証跡

## Spike 記録

### Spike(a): パターン A / B 比較の最小構成

**意図**: 「named volume + bind driver_opts」と「直接 bind mount」の `docker volume ls` 上の見え方の違いを最小構成で実証する。

**手順**:

```bash
mkdir -p /tmp/volume_test/{patternA,patternB} && cd /tmp/volume_test

cat > patternA/docker-compose.yml << 'EOF'
services:
  test:
    image: alpine
    command: sleep 3600
    volumes:
      - mydata:/data
volumes:
  mydata:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /tmp/volume_test/patternA/data
EOF

cat > patternB/docker-compose.yml << 'EOF'
services:
  test:
    image: alpine
    command: sleep 3600
    volumes:
      - /tmp/volume_test/patternB/data:/data
EOF

mkdir -p patternA/data patternB/data
cd patternA && docker compose up -d && cd ..
cd patternB && docker compose up -d && cd ..
```

**結果**: パターン A では `Volume patterna_mydata Created` のログが出た。パターン B はネットワーク作成とコンテナ起動のみで volume 作成ログなし。

### Spike(b): `docker volume ls` の出力

**意図**: パターン A / B の volume 登録状況を直接確認。

**実行**:

```bash
docker volume ls
```

**結果**:

```
DRIVER    VOLUME NAME
local     patterna_mydata
local     srcs_mariadb_data
local     srcs_wordpress_data
```

**解説**:

- `patterna_mydata` が表示されている → **パターン A の named volume は Docker に volume として登録されている**
- `patternb_*` の行は存在しない → **パターン B の直接 bind mount は volume として登録されていない**（`docker inspect <container>` の `Mounts[]` に `Type: bind` として現れるのみ）
- subject 要件「use volumes」に対して、**現行 `srcs/` の `srcs_mariadb_data` / `srcs_wordpress_data` もパターン A 方式**（`docker-compose.yml` で `driver_opts` 付きの named volume を宣言）なので同じロジックで要件を満たす

### Spike(c): `opts.json` の内容解説（`srcs_wordpress_data`）

**意図**: named volume として宣言した中身が実際には bind mount であることを Docker 側のメタデータから確認。

**実行**:

```bash
cd /var/lib/docker/volumes/srcs_wordpress_data
ls
cat opts.json
```

**結果**:

```
_data  opts.json

{"MountType":"none","MountOpts":"bind","MountDevice":"/home/torinoue/data/wordpress","Quota":{"Size":0}}
```

**解説**:

| キー | 値 | 意味 |
|------|-----|------|
| `MountType` | `none` | ファイルシステムの種類を指定しない。ホスト側のディレクトリツリーをそのまま使うサイン |
| `MountOpts` | `bind` | `mount(2)` のフラグ。`MS_BIND` 相当で、ホストのディレクトリを別の場所にマウント |
| `MountDevice` | `/home/torinoue/data/wordpress` | マウント元（ホスト側のパス）。subject の「`/home/<login>/data` 配下」要件に対応 |
| `Quota.Size` | `0` | 容量制限なし（`local` driver の `o=size=...` 指定時のみ意味を持つ） |

これは `docker-compose.yml` の以下の宣言に対応する:

```yaml
volumes:
  wordpress:
    driver: local
    driver_opts:
      type: none
      o: bind
      device: /home/torinoue/data/wordpress
```

`mount -t none -o bind <device> <target>` と等価。**「named volume の見た目で中身は bind mount」** という構造。

## 未完（持ち越し）

### `docker inspect` による `Mounts[].Type` 実測

パターン A では `Type: volume`、パターン B では `Type: bind` になるはずだが、**コンテナ名の大文字小文字ミス**（`patternA-test-1` は存在せず、正しくは `patterna-test-1`）で取得できずに時間切れ。

次セッションで再挑戦する場合の手順:

```bash
docker ps --format '{{.Names}}'                                # 実際の名前を確認
docker inspect patterna-test-1 --format '{{json .Mounts}}' | python3 -m json.tool
docker inspect patternb-test-1 --format '{{json .Mounts}}' | python3 -m json.tool
```

予想される差分（取得できたら追記予定）:

- パターン A: `"Type": "volume"`, `"Name": "patterna_mydata"`, `"Driver": "local"`
- パターン B: `"Type": "bind"`, `"Source": "/tmp/volume_test/patternB/data"`（`Name` フィールドなし）

### 後片付け（未実施）

```bash
cd /tmp/volume_test/patternA && docker compose down -v && cd ..
cd /tmp/volume_test/patternB && docker compose down -v && cd ..
rm -rf /tmp/volume_test
docker volume ls   # srcs_* だけ残ることを確認
```

`down -v` の `-v` を忘れると `patterna_mydata` が残る点に注意。

## 学び（レビュー対策メモ）

評価者が `docker volume ls` を叩いた際の想定応答:

> named volume として宣言しているが、`driver_opts` で `type: none, o: bind` を指定してホスト側のパス（`/home/torinoue/data/<service>`）を指している。これで subject の **(1) `/home/<login>/data` 配下に置く要件** と **(2) volumes を使う要件** の両方を満たす。

`Type` の比較早見表:

| 宣言方法 | `Mounts[].Type` | `docker volume ls` | subject 要件 |
|----------|-----------------|--------------------|--|
| 名前付き volume + bind driver_opts（現行） | `volume` | 出る | **満たす** |
| 直接 bind mount（`- /host:/container`） | `bind` | 出ない | 不可 |
| 匿名 volume（ホストパス指定なし） | `volume` | 出る（ハッシュ名） | ホストパス要件を満たせず NG |

## 現在のファイル状態

- **新規作成**: `session_logs/0035_session_log_inception.md`（本ログ）
- **未編集（このセッション時点）**: `dev_docs/inception_progress_snapshot.md`（次節「持ち越し事項」で更新予定）
- **未編集**: `srcs/docker-compose.yml`（現行構成が要件を満たすことを実証しただけ。コード変更なし）

## 次のセッションでやること

- タスク 0-5（VBoxManage + Debian 12 ISO 手動構築）の継続 or タスク 0-4（Debian 12 VM 移行）の完了判定
- タスク 4-7（統合テスト）を Debian 12 VM 上で実施。**本 Spike の知見をもとに T8〜T11（ボリューム永続化確認）では `docker volume ls` と `docker inspect <container> --format '{{json .Mounts}}'` を合わせて実行**する
- 未完の `docker inspect` 実測を 4-7 本体の中で消化

## 持ち越し事項（次チャットの AI への引き継ぎ）

### 反映予定（本ログ承認後に AI が実行）

- `dev_docs/inception_progress_snapshot.md` 更新:
  - **A' 抜粋（L25）の 4-7 行**: 実動 `-` → `0.5h (事前 Spike)`、備考末尾に「事前 Spike `#0035`: volume vs bind 実証済み」を追記
  - **B4 Phase 4 の 4-7 行（L189）**: 同上
  - **B1 AC 生値（L56）**: P4 `12` → `12.5`、合計 `92.5` → `93.0h`（切上げ後は **93h のまま変化なし**）
  - **B1 「直近変更」脚注（L62）**: `#0035` の事前 Spike を追記
  - **B2 Phase 4 行（L76）**: AC `12h` → `13h`（0.5 切上げ）、消化率は 11÷14=78.6% のまま（EV 不変）
  - **B2 脚注（L88）**: P4 AC を「実動 5+2+1+1.5+1.5+1+0.5=**12.5h → 13h**（4-7 本体未完了、事前 Spike のみ）」に更新
- `phase_plan.md` 完了済みには**追記なし**（4-7 本体は未完了、Spike は本体の一部）

### 注意事項

- 今回 Spike 用に作った `/tmp/volume_test/` のコンテナ・ボリュームは**次セッション冒頭で後片付けを実施すること**（上記「後片付け」手順参照）。放置すると `docker volume ls` に `patterna_mydata` が残り続けてレビュー時に混乱する
- 本 Spike は subject の要件確認が目的であり、**コード（`srcs/docker-compose.yml` 等）の変更は一切行っていない**
