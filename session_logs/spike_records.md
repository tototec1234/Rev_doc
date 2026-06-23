# Spike 記録集約

> 全セッションログから Spike 記録を横断収集したドキュメント。
> 各 Spike の詳細は元のセッションログ `session_logs/NNNN_session_log_inception.md` を参照。

---

## 目次

| セッション | 主なテーマ |
|-----------|-----------|
| [#0005](#セッション-0005) | volume マウントの「被さり」実証 |
| [#0006](#セッション-0006) | 設定ファイル読み込み順、`[mysqld]` ヘッダー |
| [#0008](#セッション-0008) | 「上流（upstream）」用語整理 |
| [#0009](#セッション-0009) | 横断タスクの是非 |
| [#0010](#セッション-0010) | fastcgi_pass のホスト名解決 |
| [#0011](#セッション-0011) | `wpuser@'%'` とソケット接続 |
| [#0016](#セッション-0016) | 匿名ユーザー認証横取り、VBoxManage |
| [#0018](#セッション-0018) | entrypoint.sh 構文チェック、PHP-FPM デフォルト |
| [#0019](#セッション-0019) | ビルド時ネットワーク、php83 -m |
| [#0020](#セッション-0020) | 環境変数 typo、DNS、memory_limit |
| [#0021](#セッション-0021) | curl とプロキシ、ポートマッピング |
| [#0025](#セッション-0025) | VBoxManage 操作、/etc/hosts 制約 |
| [#0026](#セッション-0026) | restart policy、wp CLI、compose stop/down |
| [#0027](#セッション-0027) | コンテナのホスト PID |
| [#0028](#セッション-0028) | ボリューム既存データ、GUI ブラウザ |
| [#0029](#セッション-0029) | --build なし問題、secrets 改行 |
| [#0030](#セッション-0030) | restart policy 不発（Ubuntu 22.04） |
| [#0031](#セッション-0031) | VDI on NFS、VBox.log、GUI モード |
| [#0032](#セッション-0032) | VM 再起動後の restart、systemd |
| [#0033](#セッション-0033) | docker images 形式、RepoDigests |
| [#0035](#セッション-0035) | named volume vs bind、opts.json |
| [#0036](#セッション-0036) | WorkingDirectory 失敗、vboxsf mount |
| [#0037](#セッション-0037) | docker kill vs kill -9 |
| [#0039](#セッション-0039) | make browser 環境依存 |
| [#0040](#セッション-0040) | NAT Network、VM 間疎通 |

---

## セッション #0005

### Spike: volume マウントの「被さり」実証
- **コマンド**: `docker run` で `alpine:3.21` を使い、未マウント時と `-v /tmp/test-apk:/etc/apk` 時の `ls /etc/apk/` を比較
- **結果**: 未マウントは `arch keys …` 等が見える。マウント後は空（イメージの元ファイルは**削除ではなく上書き表示**）
- **知見**: マウントはカーネルの mount。Inception では `mariadb` の `chown` 等は **volume マウント後の entrypoint** で行う必要がある

---

## セッション #0006

### Spike 1: `zaphod-` 命名による設定ファイル読み込み順の制御
- **コマンド**: `docker run --rm --entrypoint sh mariadb-test:task14 -c "ls /etc/my.cnf.d/"`
- **結果**: `mariadb-server.cnf` / `zaphod-mariadb.cnf`（アルファベット順・後勝ち）
- **知見**: `!includedir` は**辞書順**で後読みが上書き。`z` 接頭はパッケージ提供より後に読むための定番

### Spike 2: `[mysqld]` ヘッダー省略による設定無効化
- **コマンド**: `[mysqld]` なしでビルドしたイメージで `docker run` → `docker logs … | grep "port:"`
- **結果**: `port: 0`（無視）→ ヘッダー追記後に `port: 3306` に変化
- **知見**: セクションヘッダーがない行は**パースされない**

---

## セッション #0008

### Spike: 「上流（upstream）」用語の整理
- **コマンド**: （概念整理のみ）
- **結果**: 課題文の「上流」＝ `ngx_http_upstream` と同系の **fastcgi/プロキシ転送先**
- **知見**: TLS は NGINX で終端し、`fastcgi_pass` で別コンテナの PHP-FPM へ

---

## セッション #0009

### Spike: 横断タスク（2-2〜2-4 同一日）の是非
- **コマンド**: なし
- **結果**: 理解の一貫性は上がる／完了境界をログに残すとよい
- **知見**: 計画時間と実作業のトレードオフを自覚

---

## セッション #0010

### Spike: 「単体」docker run でも fastcgi_pass のホスト名解決
- **コマンド**: ユーザ定義ネットワーク＋`wordpress` 名のダミーコンテナ
- **結果**: 単一コンテナだけだと `wordpress` が DNS に無く **nginx Exited (1)** になりうる
- **知見**: 埋め込み DNS は **ユーザ定義 bridge＋サービス名**で満たす

---

## セッション #0011

### Spike: `wpuser@'%'` はコンテナ内部からソケット接続できない
- **コマンド**: `docker exec mariadb mariadb-admin ping -u wpuser -pwppassword`
- **結果**: `Access denied for user 'wpuser'@'localhost'`
- **知見**: `localhost` 省略は **UNIX ソケット** → `'%'` は **TCP 用**でソケットにはマッチしない

---

## セッション #0016

### Spike 1: MariaDB 匿名ユーザーによる認証横取り
- **コマンド**: `docker exec … mariadb -u wpuser ...` および `SELECT User, Host, plugin FROM mysql.user;`
- **結果**: 匿名 `''@'localhost'` が先にマッチし `wpuser` が拒否
- **知見**: 初期化で匿名ユーザーを**明示削除**する根拠

### Spike 2: VBoxManage `controlvm savestate` が効かない
- **コマンド**: `VBoxManage list runningvms` / `controlvm … savestate` 等
- **結果**: 空振り or 「not running」だが `VBoxHeadless` は生きている
- **知見**: Vagrant AppImage 由来で **ホストの VBoxManage が実プロセスと噛み合わない**可能性

---

## セッション #0018

### Spike 1: Alpine 3.21 で entrypoint.sh 構文チェック
- **コマンド**: `docker run -it --rm -v /vagrant:/mnt alpine:3.21 sh` → `sh -n /mnt/.../entrypoint.sh`
- **結果**: 構文エラーなし
- **知見**: 本番と同じ **busybox ash** で検証

### Spike 2: PHP-FPM デフォルト pm.*
- **コマンド**: `apk add php83-fpm` 後 `grep -E '^pm\.' /etc/php83/php-fpm.d/www.conf`
- **結果**: `pm.max_children=5` 等
- **知見**: `www.conf` は Alpine 標準値を根拠にできる

---

## セッション #0019

### Spike: ビルド時ネットワークと php83 -m 単体確認
- **コマンド**: `docker build --network host -t inception-wp:test …` / `docker run --rm --entrypoint php83 inception-wp:test -m`
- **結果**: ブリッジ DNS 問題の切り分けに。`-m` は entrypoint 差替で待機なし
- **知見**: 拡張の列挙はレビュー根拠に使える

---

## セッション #0020

### Spike 1: 環境変数 typo・欠落
- **コマンド**: 実験の背景説明
- **結果**: `CREATE DATABASE` 構文エラー、`mariadb-admin` segfault 等
- **知見**: `MARIADB_*` 三つを **WP 側と一致**で渡す

### Spike 2: デフォルト bridge とユーザ定義 bridge の DNS
- **コマンド**: 概念（`mariadb-admin ping -h mariadb` 失敗の背景）
- **知見**: **ユーザ定義 bridge**でコンテナ名解決が期待どおり

### Spike 3: wp core download と memory_limit
- **コマンド**: 背景（Extractor で OOM）
- **結果**: 128M 不足例
- **知見**: `memory_limit` を CLI 共有 INI で上げる

---

## セッション #0021

### Spike 1: Mac の curl が解決失敗なのに ping は通る
- **コマンド**: `env | grep -i proxy`、`env -u … curl -vk https://…`
- **結果**: プロキシ経由の解釈差
- **知見**: `curl` は **HTTP(S)_PROXY** の影響を受けやすい

### Spike 2: https://toruinoue.42.fr が拒否、:4443 は通る
- **コマンド**: 背景（Vagrant ポートマップ）
- **結果**: ブラウザは **443 省略**。ホスト 443 に何もなければ `ERR_CONNECTION_REFUSED`
- **知見**: 省略 URL で見るなら **443 転送**に合わせる

---

## セッション #0025

### Spike 1: VBoxManage による VM 操作フロー（校舎・sudo なし）
- **コマンド**: `list vms` / `startvm` / `showvminfo` / `natpf1` / `sharedfolder add` 等
- **結果**: Vagrant なしで同等操作が可能
- **知見**: 共有フォルダ `add` は **VM 停止中**。1024+ 番ポートは sudo 不要

### Spike 2: 校舎で /etc/hosts 編集不可
- **コマンド**: `sudo nano /etc/hosts`（失敗例）、`curl -k -v https://127.0.0.1:8443/`
- **結果**: WP が `https://127.0.0.1/` へリダイレクト → ホスト 443 空で**接続拒否**
- **知見**: VM 内 `curl` は問題化しにくい

---

## セッション #0026

### Spike 1: restart: unless-stopped が docker kill 後に再起動しない
- **コマンド**: `docker inspect … RestartPolicy` / `docker kill wordpress` / `docker events …`
- **結果**: `Exited (137)`、start イベントなし
- **知見**: 後続タスクで再検証

### Spike 2: wp CLI による操作
- **コマンド**: `docker exec wordpress wp --allow-root --path=/var/www/html post list`
- **結果**: 投稿一覧表示
- **知見**: root なら `--allow-root`

### Spike 3: NGINX に WordPress ボリュームが要る理由
- **コマンド**: なし（nginx.conf 動作の説明）
- **結果**: 静的配信は NGINX 側 FS → ボリューム無しだと 404
- **知見**: `wordpress_data:/var/www/html` を NGINX にも

### Spike 4: compose stop / down / down -v
- **コマンド**: 表（概念）
- **知見**: ボリューム保持なら DB 再初期化されない

### Spike 5: container_name 未指定時の名寄せの罠
- **コマンド**: 背景
- **結果**: 古い `docker run --name wordpress` が `docker exec wordpress` を食う
- **知見**: **明示的 container_name** が安全

---

## セッション #0027

### Spike: コンテナのホスト PID
- **コマンド**: `docker inspect --format '{{.State.Pid}}' mariadb` / `docker top mariadb` / `ps aux | grep <PID>`
- **結果**: ホスト `ps` に `mariadbd` が見える
- **知見**: コンテナ＝**名前空間付き通常プロセス**

---

## セッション #0028

### Spike 1: ボリューム既存データと environment
- **コマンド**: 誤設定のまま `docker compose down` / `up -d` → ブログは正常
- **結果**: 初回以外は env が効かない**ように見える**
- **知見**: `down -v` で初めて不整合が顕在化

### Spike 2: VirtualBox VM で GUI ブラウザ
- **コマンド**: `export DISPLAY=:0; firefox &`
- **結果**: 表示可能
- **知見**: SSH では `DISPLAY` 未設定で GUI 起動不可

---

## セッション #0029

### Spike 1: --build なし up で entrypoint 変更が反映されない（segfault）
- **コマンド**: `docker compose up --detach`（`--build` なし）→ `docker logs wordpress`
- **結果**: `Segmentation fault` ループ
- **知見**: `COPY` されたスクリプトは **再ビルド**が必要

### Spike 2: シェル変数と環境変数
- **コマンド**: `MARIADB_PASSWORD=$(cat /run/secrets/...| tr -d '\n')` の挙動
- **知見**: 同プロセス内の参照なら `export` 必須ではない

### Spike 3: secrets 末尾改行
- **コマンド**: `wc -c` / `xxd | tail -1`
- **知見**: vim 保存で `0a` が付く。`tr -d '\n'` や `printf` で作る

### Spike 4: down -v でも bind のホストデータ残存
- **コマンド**: `driver_opts` bind の下で `down -v` 後 `up --build`
- **結果**: 初期化スキップ
- **知見**: ホスト `…/data/…` の **中身手削除**が完全リセット

---

## セッション #0030

### Spike: Docker restart policy が Ubuntu 22.04 で不発
- **コマンド**: 最小 `docker run --restart=always` + `docker kill` + `docker ps -a`
- **結果**: いずれも `Exited (137)` のまま、`RestartCount=0`
- **知見**: `docker events` に `start` なし。**後続で再検証**

---

## セッション #0031

### Spike 1: VDI on NFS が VBoxHeadless 落ちの原因か
- **コマンド**: `VBoxManage showvminfo … | grep LogFldr` / `setproperty machinefolder` 等
- **結果**: ext4 へ移しても**症状不変** → NFS 単独が主因ではない
- **知見**: 公式は NFS 上 VDI 非推奨だが**今回の症状とは独立**

### Spike 2: VBox.log 末尾
- **コマンド**: `tail -80 VBox.log` / `grep -iE 'error|fail|…'`
- **結果**: ゲスト起動成功ログの直後に**無言終了**
- **知見**: ゲスト内クラッシュでなく**外部 kill** 仮説

### Spike 3: GUI モードで目視
- **コマンド**: `vb.gui = true` で `vagrant up`
- **結果**: VM は正常。Vagrant は `poweroff` 誤検知
- **知見**: **Vagrant の state 取得バグ/不整合**疑い

### Spike 4: peer 構成の再現
- **コマンド**: peer の `Vagrantfile`+`init.sh` で `vagrant up`
- **結果**: 同じ poweroff 誤検知
- **知見**: **自分の記述ミスではなく校舎 iMac + VBox+Vagrant 連携の問題**と断定

---

## セッション #0032

### Spike 1: restart: always が VM 再起動後に効かない
- **コマンド**: `docker ps -a` / `docker logs mariadb`
- **結果**: `Exited 127`（command not found）
- **知見**: **共有フォルダ未マウント**で secrets パスが死ぬ

### Spike 2: systemd RequiresMountsFor=/vagrant
- **コマンド**: `override.conf` 作成 → reboot
- **結果**: 効果なし
- **知見**: HGFS/vboxsf は**通常 mount 扱いと噛み合わない**

### Spike 3: inception.service 初回版
- **コマンド**: `systemctl status inception.service` / `journalctl -u …`
- **結果**: `CHDIR` 失敗
- **知見**: `WorkingDirectory` は `ExecStartPre` より**前**に検証

---

## セッション #0033

### Spike 1: docker images に CREATED が無い
- **コマンド**: `docker images`
- **結果**: `DISK USAGE` 等新形式
- **知見**: `--format` で `CreatedAt` 可

### Spike 2: pull / build 判定（RepoDigests）
- **コマンド**: `docker image inspect … --format 'Created=… | RepoDigests=…'`
- **知見**: `sha256` 付きなら registries 由来。空なら**ローカル build のみ**

### Spike 3: docker history の COMMENT
- **コマンド**: `docker history srcs-mariadb:latest --no-trunc`
- **結果**: `buildkit.dockerfile.v0`
- **知見**: BuildKit 経由 build の痕跡

---

## セッション #0035

### Spike (a): パターン A/B 最小比較
- **コマンド**: 一時 `docker-compose.yml` 2 種（named volume+`driver_opts` bind vs 直接 bind）
- **結果**: A のみ `Volume … Created` ログ
- **知見**: **subject「volumes」**のため A 型が有効

### Spike (b): docker volume ls
- **コマンド**: `docker volume ls`
- **結果**: `patterna_mydata` は出る。`patternb_*` は出ない
- **知見**: 直接 bind は `volume ls` に**載らない**

### Spike (c): opts.json
- **コマンド**: `cat /var/lib/docker/volumes/srcs_wordpress_data/opts.json`
- **結果**: `MountDevice` にホストパス
- **知見**: **named volume だが実体は bind** の証跡

---

## セッション #0036

### Spike 1: WorkingDirectory 方式（案X）の失敗
- **コマンド**: `systemctl enable inception.service` → `reboot` → `systemctl status …`
- **結果**: `status=200/CHDIR`
- **知見**: `media-sf_*.mount` が起動前に**静的に存在せず**

### Spike 2: media-sf_inception.mount の有無
- **コマンド**: マウント前後の `systemctl list-units --type=mount`
- **知見**: vboxsf は**事後的に** mount unit が現れる

### Spike 3: Guest Additions ビルド警告
- **コマンド**: `journalctl -b | grep vboxadd`
- **知見**: `gcc` 等不足で再ビルド失敗

---

## セッション #0037

### Spike 1: docker events / AppArmor
- **コマンド**: `docker events`、`dmesg`
- **結果**: `die` は届く。AppArmor `DENY` なし
- **知見**: restart manager 側の話

### Spike 2: docker kill vs sudo kill -9 <PID>
- **コマンド**: `docker inspect --format '{{.State.Pid}}' mariadb` → `sudo kill -9` → `RestartCount` 確認
- **結果**: `kill -9` で **restart 発動**
- **知見**: `docker kill` は**手動停止**扱いで policy が飛ばない（moby issues 参照）

---

## セッション #0039

### Spike: make browser の環境依存
- **コマンド**: `make browser`
- **結果**: `xdg-open` が snap 等で失敗
- **知見**: **GUI ターゲットは再現性低い**。`curl-https` を主軸に

---

## セッション #0040

### Spike 1: NAT/Host-Only 比較
- **結果**: Host-Only が `Invalid setting` になり NAT Network へ
- **知見**: 校舎制約

### Spike 2: VM 間疎通不能の切り分け
- **結果**: IP 重複・SSH 接続先混同・DHCP・hosts の順に解消
- **知見**: 最終的に `https://toruinoue.42.fr` 到達

### Spike 3: クローン後のポートフォワード
- **結果**: NAT PF 重複
- **知見**: VM ごと 3322/3323, 443/444, 8443/8444 に分離

### Spike 4: srcs/vm/Makefile 検証
- **結果**: 手動 VBoxManage を削減
- **知見**: レビュー実演操作の定型化

---

## Spike なしセッション

| セッション | 備考 |
|-----------|------|
| #0007 | 新規 Spike なし（#0006 参照） |
| #0022 | 採用なし |
| #0024 | 採用なし |
| #0038 | 新規なし（先行ログ参照） |
