# セッションログ #0031

> 日付: 2026-04-20
> セッション種別: タスク 0-4（Debian 12 VM 移行）— **中断、Vagrant 断念、案 A（VBoxManage 手動）は次セッションへ**
> 対応フェーズ: 0
> 開始: 2026-04-20 20:47
> 終了: 2026-04-20 21:39
> 実作業時間: 2.0h
> 計画時間: 3h（タスク 0-4 消化 2.0h / 残 1.0h は保留・次タスク 0-5 に転用想定）

## このセッションで完了したこと

### 校舎 iMac 環境のセットアップ
- `~/goinfre/VirtualBox_VMs` を VBox `machinefolder` に設定（`~/.config/VirtualBox/VirtualBox.xml` 永続化確認）
- `~/goinfre/.vagrant.d` に `VAGRANT_HOME` を退避（`/home/torinoue` 9.4G 枯渇回避）
- 旧 VM `0417Inception_vm`（Ubuntu 22.04）をシャットダウン → ホスト 443 解放

### Vagrantfile / init.sh の整備（自分版）
- Debian 12 + VirtualBox 向けに `srcs/vm/Vagrantfile` / `init.sh` を作成（旧 Ubuntu + VMware Fusion 版はコメントで履歴保存）
- init.sh を Debian 向けに修正（`linux/debian` repo、`VERSION_CODENAME` 展開、`torinoue` ユーザー chown 除去）
- これらは Vagrant 断念後に `Vagrantfile_torinoue` / `init.sh_torinoue` へ退避、peer 版で上書き

### タイポ `toruinoue` → `torinoue` 一括修正
- 対象: `dev_docs/phase_plan.md`（3 箇所）, `dev_docs/inception_progress_snapshot.md`（1 箇所）, `dev_docs/memo.txt`（1 箇所）, `dev_docs/0021_doucker_run_manual.md`（8 箇所）, `srcs/.env.example`（ドライバー手動）, `srcs/vm/init.sh`（ドライバー手動）
- 履歴セッションログ・クイズ内は温存（過去の事実記録）

### Vagrant 経由 Debian 12 VM 起動試行 → 失敗確定
- `vagrant up` が常に「invalid state ... poweroff」エラー
- **GUI モード（`vb.gui = true`）で目視確認**: VM 自体は login プロンプトまで正常起動、`vagrant` ユーザーでログイン可能
- Vagrant/VirtualBox の state polling が**この iMac 環境で機能しない**と判定
- peer から入手した「校舎で成功と報告された」Ubuntu 22.04 版 Vagrantfile + init.sh でも同症状を再現
- 結論: **Vagrant 完全断念**。次セッションで **VBoxManage + Debian 12 ISO 手動構築**（案 A、新タスク 0-5 起票予定）

## Spike 記録

### Spike 1: VBox VDI の NFS 配置が VBoxHeadless 異常終了の原因か

**仮説**: NFS (sgoinfre) 上の VDI に対して VirtualBox の file locking / fsync / `O_DIRECT` が機能せず VM プロセスが kill されている。

**コマンド**:

```bash
# 旧配置確認（sgoinfre/NFS）
VBoxManage showvminfo vm_default_1776685657495_60155 --machinereadable | grep -i '^LogFldr'
# → /home/torinoue/sgoinfre/VirtualBox_Inception_torinoue/vm_default_.../Logs

# goinfre（ローカル ext4）へ切替
df -h ~/goinfre      # /dev/sda2 754G 空き、ext4
mkdir -p ~/goinfre/VirtualBox_VMs
VBoxManage setproperty machinefolder ~/goinfre/VirtualBox_VMs
VBoxManage list systemproperties | grep "Default machine folder"
# → /home/torinoue/goinfre/VirtualBox_VMs（永続化確認）

cd ~/torinoue_inception/srcs/vm
vagrant destroy -f
vagrant up
```

**結果**:
- 新 VM の `VBox.log` 冒頭で `File system of '...disk001.vmdk' is ext4` と確認（NFS でない）
- にもかかわらず **同じ症状を再現**（25s ブート後に Vagrant が poweroff 判定、VBoxHeadless ログ突然終了）

**解説**:
- sgoinfre(NFS) → goinfre(ext4) 切替で症状不変 ＝ **NFS は真因ではない**
- VBox 7.0.x は NFS 上の VDI を公式非推奨だが、今回の症状はそれに起因しない
- `VBoxManage setproperty machinefolder` は 1 回で `VirtualBox.xml` に反映され永続化する

### Spike 2: VBox.log 末尾の解析（VBoxHeadless は外部から kill されている）

**コマンド**:

```bash
LOGFLDR=$(VBoxManage showvminfo vm_default_1776686458243_66686 --machinereadable | grep -i '^LogFldr=' | cut -d'=' -f2- | tr -d '"')
tail -80 "$LOGFLDR/VBox.log"
grep -iE 'error|fail|fatal|abort|guru|verr_|sig' "$LOGFLDR/VBox.log"
```

**結果**（抜粋、goinfre 版 VM）:

```
00:00:00.058091 File system of '...disk001.vmdk' is ext4
00:00:00.044431 Console: Machine state changed to 'Starting'
00:00:04.972316 VMMDev: Guest Log: BIOS: Boot : bseqnr=1, bootseq=0032
00:00:22.059633 VMMDev: Guest Additions information report: Version 7.2.4 r170995
00:00:25.823519 VMMDev: Guest Log: OS Release: 6.1.0-40-amd64
00:00:25.858294 VMMDev: Guest Additions capability report: ... graphics: yes
（以降ログなし、error/fail/abort/sig 系の出力一切なし）
```

**解説**:
- ~25s でゲスト OS（Debian 12 bookworm, kernel 6.1.0-40）が正常起動
- Guest Additions 7.2.4 正常ロード、DHCP 取得 (10.0.2.15) 完了
- 以降のログが突然途切れる＝ **VBoxHeadless プロセスが外部シグナルで終了させられた**
- VM 内部エラーではない（guru meditation, SIGSEGV, VERR_ 等の痕跡なし）
- 真因候補: (a) Vagrant の state polling 不具合, (b) 42 Tokyo 校舎 iMac 固有の管理プロセス, (c) `systemd-logind` の session scope による headless プロセス停止 等

### Spike 3: GUI モードで VM 目視確認（Vagrant の誤検知と確定）

**手順**:

```ruby
# srcs/vm/Vagrantfile（当時は自分版）に 1 行追加
config.vm.provider "virtualbox" do |vb|
  vb.gui = true          # ← デバッグ用
  vb.memory = "2048"
  vb.cpus = 2
end
```

```bash
vagrant destroy -f
vagrant up
# Vagrant 側: 「invalid state ... poweroff」エラー
# 同時に VirtualBox GUI ウィンドウが開き、Debian 12 boot → login プロンプトが表示される
# login: vagrant / Password: vagrant → ログイン成功、シェル操作可能
```

**解説**:
- **VM 自体は完全に正常動作**している（カーネルは生きている、ネットワーク OK、ユーザーログイン OK）
- Vagrant 側の `VBoxManage showvminfo` state 取得が「poweroff」を返している＝ Vagrant の **誤検知**
- 以降 Vagrant 経由の自動構成はこの iMac 環境では実現困難と判定

### Spike 4: peer 構成の再現（自分の構成の瑕疵ではないと確定）

**目的**: 「校舎で成功と報告された」 Ubuntu 版 Vagrantfile + init.sh で症状を再現確認。

**入手物**:
- `srcs/vm/Vagrantfile`（73 行、`bento/ubuntu-22.04`, `--ioapic on`, `vb.memory 4096`, `vb.gui true`, `--cpus 2` via `vb.customize`, `--vram 256`, `forwarded_port 443→443`, synced_folder `"../../", "/vagrant"`）
- `srcs/vm/init.sh`（32 行、`linux/ubuntu` repo、`${UBUNTU_CODENAME:-$VERSION_CODENAME}` 両対応記法、`default-mysql-client` 追加、chown 無しで `/home/torinoue/data/{mariadb,wordpress}` mkdir のみ）

**自分版との主要差分**:

| 項目 | 自分版 | peer 版 |
|---|---|---|
| `config.vm.box` | `bento/debian-12` | `bento/ubuntu-22.04` |
| `vb.memory` | 2048 | 4096 |
| CPU 指定 | `vb.cpus = 2` | `vb.customize [..., "--cpus", "2"]` |
| `--ioapic` | 未設定 | **on** |
| `--vram` | 既定 (16MB) | 256 |
| Docker repo | `linux/debian` | `linux/ubuntu` |

**手順**:

```bash
mv srcs/vm/Vagrantfile srcs/vm/Vagrantfile_torinoue
mv srcs/vm/init.sh srcs/vm/init.sh_torinoue
# peer 版を srcs/vm/Vagrantfile, srcs/vm/init.sh に配置（ドライバー手動）
cd srcs/vm
vagrant destroy -f
vagrant up
```

**結果**:
- **同じ「invalid state ... poweroff」エラーを再現**
- GUI ウィンドウでは Ubuntu 22.04 も正常起動、login: vagrant で入れる
- `vagrant ssh` は失敗（Vagrant が VM を poweroff と認識）

**解説**:
- box（Debian/Ubuntu）、`--ioapic`、メモリ量、CPU 指定経路のいずれも真因ではない
- **校舎 iMac 環境では Vagrant + VirtualBox の連携自体が機能しない**と確定
- 真因はさらに深い層（VirtualBox 側のイベント通知、Vagrant の状態ポーリング、または 42 Tokyo 校舎 iMac の環境固有制約）のいずれか。**費用対効果が低いため撤収**

## PoC 記録

### PoC 1: `bento/debian-12` Vagrant box を校舎 iMac で起動

- **目的**: タスク 0-4 Spike1「最小再現テストで restart 発火」の前提となる Debian 12 VM を Vagrant 経由で再構築
- **手順**:
  1. `bento/debian-12` 固定 box
  2. VirtualBox 2048MB / 2CPU
  3. provision: Docker 公式 apt (`linux/debian`) + make + `usermod -aG docker vagrant`
  4. `vagrant up` で一発構築
- **結果**: **Fail**。VM は GUI で起動するが Vagrant が poweroff と誤検知し以降の自動構成不可
- **判定**: **Vagrant 路線断念**。次セッションで案 A（VBoxManage + Debian 12 ISO 手動）に転換、新タスク 0-5 を起票予定

### PoC 2: peer の「校舎成功」Ubuntu 構成を再現

- **目的**: 自分の構成に固有の問題か、環境側の問題かを切り分け
- **手順**: peer 版 Vagrantfile + init.sh を `srcs/vm/` に配置、`vagrant destroy -f && vagrant up`
- **結果**: **Fail**。同じ poweroff 誤検知、GUI では login まで成功
- **判定**: **自分の構成に瑕疵はなく、校舎 iMac 特有の Vagrant+VBox 連携不具合**と確定。Vagrant 断念の根拠が強化された

## 現在のファイル状態

- **新規/置換**:
  - `srcs/vm/Vagrantfile`（peer 版を配置、73 行、Ubuntu 22.04）
  - `srcs/vm/Vagrantfile_torinoue`（自分版退避、139 行、Debian 12 + 旧 VMware Fusion 履歴コメント付き）
  - `srcs/vm/init.sh`（peer 版を配置、32 行、Ubuntu 向け）
  - `srcs/vm/init.sh_torinoue`（自分版退避、30 行、Debian 向け）
- **更新**:
  - `dev_docs/phase_plan.md`（タスク 0-4 新規追加、`toruinoue`→`torinoue` タイポ修正 3 箇所）
  - `dev_docs/inception_progress_snapshot.md`（タスク 0-4 追加、B1/B2/B4 再計算、タイポ修正 1 箇所）
  - `dev_docs/memo.txt`（タイポ修正 1 箇所）
  - `dev_docs/0021_doucker_run_manual.md`（タイポ修正 8 箇所）
  - `srcs/.env.example`（`YOUR_LEARNER_USERNAME` 変数化、ドライバー手動）
- **未コミット（前セッション持ち越し + 本セッション分）**:
  - `dev_docs/0420docker_logs/log_{mariadb,nginx,wordpress}`（新規、旧 `log_*` からの移動）
  - 旧 `log_{mariadb,nginx,wordpress}`（repo root 配下、削除）
  - `session_logs/0030_session_log_inception.md`（index/working-tree 整合が崩れている: ` D` と `??` が同時表示。`git add session_logs/0030_session_log_inception.md` で再トラッキング要）
- **残置（次セッション以降で処遇決定）**:
  - `srcs/vm/Vagrantfile*` / `init.sh*` の 4 ファイル — IaC 比較資料の引用として残すか、提出前に整理するか

## 次のセッションでやること

### 主目的: タスク 0-5（新規）「VBoxManage + Debian 12 ISO 手動構築」

1. Debian 12 netinst ISO の入手 → `~/goinfre/iso/` に配置
2. `VBoxManage createvm / modifyvm / storagectl / storageattach` で VM 定義
3. ISO ブート → インストーラで Debian 12 を最小構成 + ssh-server でインストール
4. `VBoxManage startvm --type gui` で起動確認（Spike 3 で成功確認済みの経路）
5. ゲスト内で Docker 公式 apt から `docker-ce docker-ce-cli containerd.io docker-compose-plugin` を導入
6. Spike1 最小再現テスト（`docker run -d --restart=always ... && docker kill ...`）で restart 発火を確認
7. 結果が OK ならタスク 0-5 完了、続けて別セッションで 4-7 統合テスト（T8〜T11）を再開

### 補助タスク（優先度 中）
- IaC 比較資料 `dev_docs/iac_reflection.md` 作成（コンテナ vs VM、Vagrant vs Docker 視点、本日の挫折体験を昇華、レビュー用）
- `srcs/vm/Vagrantfile*` / `init.sh*` の提出前整理方針決定
- git 未コミット物のコミット（上記「未コミット」節）

## 未解決事項

- 校舎 iMac での Vagrant+VBox poweroff 誤検知の真因は未特定（深追いしない方針で合意）
- `dev_docs/vm_setup_manual.md` は既存だが手順の最新化・完全化が必要（タスク 0-5 で実施）
- `srcs/vm/` の旧 Vagrant 資産の保持方針未決
- `dev_docs/iac_reflection.md` 未作成

## 新しいチャット開始時のコピペ用指示文

```
Inception 課題（42Tokyo）を進めています。
以下を読んで現在地を把握してから作業を始めてください:
- dev_docs/phase_plan.md（全体計画・運用ルール・学習論点・完了済み）
- dev_docs/inception_progress_snapshot.md（進捗数値・タスク表・クイズ単独）
- session_logs/0031_session_log_inception.md（Vagrant 断念、案 A（VBoxManage 手動）へ転換）

今日やること: タスク 0-5（新規）「VBoxManage + Debian 12 ISO 手動構築」

環境: 校舎 iMac + VirtualBox、Vagrant は使用しない（#0031 Spike 1〜4 で不適切と確定）

セッション開始時刻の記録:
date '+%Y-%m-%d %H:%M'
```

## 持ち越し事項（次チャットの AI への引き継ぎ）

### 未反映の内容
- **タスク 0-4 は「中断（Vagrant 断念）」扱い**: 消化 2.0h / 計画 3h、残 1.0h は保留（次タスク 0-5 に転用想定）
- **タスク 0-5（VBoxManage + Debian 12 ISO 手動構築）を新規起票予定**: 計画 3h、次セッション着手
- 本セッションの実動 2.0h は `inception_progress_snapshot.md` B4 フェーズ 0・タスク 0-4 の「実動」列に未転記
- Spike 1〜4、PoC 1〜2 は本ログのみに記録済み

### 理由
ドライバーが「完了済み」チェック・時間記入・新タスク追加を承認してから AI が反映する運用ルール（`phase_plan.md` の「phase_plan.md の更新手順」）のため。次チャット冒頭で以下 3 点をドライバーに承認依頼する:

1. 0-4 の実動 **2.0h** を B4 に転記（**完了チェックは入れない**、状態は「中断」）
2. 0-5（VBoxManage 手動構築）を `phase_plan.md` 「未確認事項」に追加、B4 に 1 行追加（BAC 3h、実動 `-`、着手日 未定）
3. B1・B2 の再計算（タスク BAC: 111h + 3h = **114h**、全体 BAC: 143h + 3h = **146h**、フェーズ 0 BAC: 20h + 3h = **23h**）

### 次チャット（#0032）でやること（進捗ドキュメント更新の確認フロー）
1. ドライバーが上記 3 点を承認
2. AI が `phase_plan.md` / `inception_progress_snapshot.md` を一括更新（diff を事前提示）
3. その後タスク 0-5 の本作業に着手
