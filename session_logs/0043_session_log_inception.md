# セッションログ #0043

> 日付: 2026-04-26
> セッション種別: M2 Mac + VMware Fusion 環境での Vagrant/Docker 構成修正・疎通確認
> 対応フェーズ: 0（横断的タスク / 環境整備）
> 実施環境: M2 Mac + VMware Fusion + bento/ubuntu-22.04（aarch64）/ Vagrant 2.4.9 / Docker 29.4.0
> 開始: 2026-04-26 10:30（ドライバー申告）
> 終了: 2026-04-26 13:09
> 実作業時間: 2.6h
> 計画時間: —（トラブルシュート主体のため計画外）

## このセッションで進めたこと

M2 Mac + VMware Fusion 環境で Inception の Vagrant/Docker 構成を修正し、ホストブラウザから WordPress ブログへのアクセスを確認するまでを実施。複数のトラブルを順次解決し、**`vagrant destroy -f && vagrant up --provision` 一発で動作する状態**に到達。

### 解決した問題

| # | 問題 | 原因 | 解決策 |
|---|------|------|--------|
| 1 | VMware Fusion 窓が表示されない | `vf.gui` 未設定 | `Vagrantfile` に `vf.gui = true` 追加 |
| 2 | ホストディスク枯渇（空き 65Mi） | GUI パッケージ（xfce4/firefox）インストール試行中に容量消費 | `~/Library/Caches/vscode-cpptools` 等を削除して +16Gi 確保、GUI 導入は中止 |
| 3 | Docker repo 404 エラー | `init.sh` で `linux/debian` を指定していた | `linux/ubuntu` に修正 |
| 4 | Docker コンテナ内 DNS 解決失敗 | systemd-resolved stub（127.0.0.53）がコンテナから使えない | `/etc/docker/daemon.json` で `"dns":["8.8.8.8","1.1.1.1"]` を設定 |
| 5 | volume bind mount 失敗 | typo: 作成パス `/home/toruinoue/` vs compose 展開値 `/home/torinoue/` | 正しいスペル `/home/torinoue/data/...` で作成 |

### 最終構成（動作確認済み）

- **Vagrantfile**: `bento/ubuntu-22.04` / `vmware_fusion` / `vf.gui = false`（GUIは不要と判断）
- **init.sh**: Docker repo=ubuntu / DNS設定 / `/home/torinoue/data/{mariadb,wordpress}` 作成
- **docker-compose.yml**: 変更なし（`${YOUR_LEARNER_USERNAME}` → `torinoue` 展開で正常動作）

## Spike 記録

- **Spike: Docker コンテナ内 DNS 解決失敗の切り分け手順**
  - コマンド:
    ```bash
    # 1) VM から IP 疎通
    ping -c 3 8.8.8.8
    # 2) VM から DNS 名疎通
    ping -c 3 raw.githubusercontent.com
    # 3) コンテナ内疎通
    docker run --rm alpine sh -c "apk add --no-cache curl >/dev/null && curl -I https://raw.githubusercontent.com"
    ```
  - 結果: 1)2) OK、3) `curl: (6) Could not resolve host` → Docker デーモン側 DNS 問題確定。
  - 解説: Ubuntu の `/etc/resolv.conf` は `127.0.0.53`（systemd-resolved stub）を指すが、Docker コンテナからは到達できないことがある。`/etc/docker/daemon.json` で公開 DNS（8.8.8.8 等）を直接指定すると安定。Inception レビューで「コンテナがネットに出られない」系トラブルの定番切り分けとして覚えておく。

- **Spike: VMware Fusion GUI 表示設定**
  - コマンド（Vagrantfile）:
    ```ruby
    config.vm.provider "vmware_fusion" do |vf|
      vf.gui = true   # 窓表示
      vf.memory = "4096"
      vf.cpus = 2
    end
    ```
  - 結果: VMware Fusion ウィンドウが表示される。ただし Bento 箱はサーバ版のため CUI 画面のみ。デスクトップ GUI を出すには `ubuntu-desktop` 等の導入が別途必要。
  - 解説: `vf.gui = true` は「VMware の窓を出す」であって「ゲスト OS にデスクトップがある」ではない。Inception 用途では `vf.gui = false` で十分（CUI 運用）。レビュー時に「VM 動いてるか目視確認したい」場合のみ `true` に切り替える運用が現実的。

- **Spike: macOS ディスク枯渇時の緊急削除候補**
  - コマンド:
    ```bash
    du -sh ~/Library/Caches/* | sort -h | tail -20
    rm -rf ~/Library/Caches/vscode-cpptools
    rm -rf ~/Library/Caches/Homebrew/*
    rm -rf ~/Library/Caches/pip
    ```
  - 結果: `vscode-cpptools`（7.6G）、`Google`（5.0G）等が大容量。削除で +16Gi 確保。
  - 解説: macOS の `~/Library/Caches/` は再生成可能なキャッシュが多く、緊急時の削除候補として有効。ただし Chrome 等起動中のアプリは `Permission denied` になるので終了後に再実行。Vagrant/Docker 作業前にホスト空き 10Gi 以上を確保しておくと安全。

## 現在のファイル状態

- 更新: `srcs/vm/init.sh`（Docker repo URL 修正 / DNS 設定追加 / data ディレクトリ作成）
- 更新: `srcs/vm/Vagrantfile`（`vf.gui` 設定追加）
- 新規: `session_logs/0043_session_log_inception.md`（本ログ）

## 次のセッションでやること

- 本セッションは環境トラブルシュート主体。次回は本来の Inception タスクに復帰。
- [#0042](0042_session_log_inception.md) の「次のセッションでやること」参照（natnet42 DHCP 復旧 or タスク 5-2 クリーンビルドテスト）。

## 未解決事項

- なし（M2 Mac + VMware Fusion 環境での動作は確認済み）

## 一次資料（今回参照）

- [Vagrant VMware Provider Configuration](https://developer.hashicorp.com/vagrant/docs/providers/vmware/configuration)
- [Docker daemon.json configuration](https://docs.docker.com/engine/reference/commandline/dockerd/#daemon-configuration-file)
- [Install Docker Engine on Ubuntu](https://docs.docker.com/engine/install/ubuntu/)

## 新しいチャット開始時のコピペ用指示文

```
Inception課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- session_logs/0043_session_log_inception.md（M2 Mac + VMware Fusion 環境修正、完了）

今日やること:
1. natnet42 DHCP 応答喪失の本復旧（dev_docs/0425natnet42_dhcp_pending.md の Step A〜F を順に実施）
2. または タスク 5-2（クリーンビルドテスト、`make re` でゼロから再構築）

セッション開始時刻の記録（ターミナルで実行し、結果をチャットに貼る）:
date '+%Y-%m-%d %H:%M'
```
