# VirtualBox VM セットアップガイド - Inceptionプロジェクト用

## 目次

1. [システムリソースの確認](#システムリソースの確認)
2. [CPUアーキテクチャの確認](#cpuアーキテクチャの確認)
3. [ディスク容量の問題と解決](#ディスク容量の問題と解決)
4. [goinfreディレクトリでの作業](#goinfreディレクトリでの作業)
5. [VirtualBox VM設定](#virtualbox-vm設定)
6. [次のステップ](#次のステップ)

---

## システムリソースの確認

### メモリとCPUの確認

```bash
# メモリ使用状況を確認
free -h

# CPUコア数を確認
nproc
```

**確認結果:**
- **メモリ**: 7.6GB total、3.0GB available
- **CPU**: 6コア
- **Swap**: 2.0GB（1.8GB使用中 = メモリ不足気味）

### ディスク容量の確認

```bash
# ホームディレクトリの容量を確認
df -h ~
```

**確認結果:**
- `/home/torinoue` (`/dev/sdb`): 9.4GB total、**100%使用中**（容量不足）
- `/home/torinoue/goinfre` (`/dev/sda2`): 916GB total、**526GB空き**（40%使用）

---

## CPUアーキテクチャの確認

### 確認コマンド

```bash
# 最も簡単な方法
uname -m

# 詳細なCPU情報
lscpu

# アーキテクチャのみ
arch
```

**確認結果:**
- アーキテクチャ: `x86_64`
- Debian ISO選択: **64-bit PC (amd64)**

### アーキテクチャ対応表

| コマンド出力 | Debianのアーキテクチャ名 | 説明 |
|------------|------------------------|------|
| `x86_64` | **amd64** | 64-bit PC（最も一般的） |
| `aarch64` | **AArch64** | 64-bit ARM |
| `armv7l` | **armhf** | Hard Float ABI ARM |
| `i386`, `i686` | **i386** | 32-bit PC |

**結論**: `amd64`版のDebian ISOイメージをダウンロード

---

## ディスク容量の問題と解決

### 問題の発生

VirtualBoxで以下のエラーが発生：
```
Failed to set the global VirtualBox extra data for key GUI/RecentFolderCD to value {/home/torinoue/Downloads}.
```

**原因**: `/home/torinoue`のディスク容量が100%使用中

### 容量確認コマンド

```bash
# ホームディレクトリ内の各フォルダのサイズを確認
du -sh ~/* 2>/dev/null | sort -h

# ゴミ箱のサイズを確認
du -sh ~/.local/share/Trash

# キャッシュのサイズを確認
du -sh ~/.cache
```

### 容量確保の方法

#### 1. ゴミ箱を空にする

```bash
# ゴミ箱の内容を確認（削除はしません）
ls -lh ~/.local/share/Trash/files/

# ゴミ箱を空にする
rm -rf ~/.local/share/Trash/files/*
rm -rf ~/.local/share/Trash/info/*
```

**注意**: `expunged`フォルダ内のファイルは権限エラーで削除できない場合があります（別ユーザーが所有しているファイル）

#### 2. キャッシュを削除

```bash
# 一時ファイルを削除（安全）
rm -rf ~/.cache/* 2>/dev/null
```

#### 3. snapパッケージの古いリビジョンを削除

```bash
# 無効化されたsnapパッケージを確認
snap list --all | grep disabled

# 無効化されたsnapパッケージの古いリビジョンを削除
sudo snap list --all | awk '/disabled/{print $1, $3}' | while read snapname revision; do sudo snap remove "$snapname" --revision="$revision"; done
```

---

## goinfreディレクトリでの作業

### goinfreディレクトリとは

`~/goinfre`は別パーティション（`/dev/sda2`）にマウントされており、容量に余裕があります。

### ディレクトリの確認

```bash
# goinfreディレクトリに移動
cd ~/goinfre

# 現在のディレクトリを確認
pwd

# ディスク容量を確認
df -h ~/goinfre
```

**確認結果:**
- パーティション: `/dev/sda2`
- 総容量: 916GB
- 使用量: 343GB（40%）
- **空き容量: 526GB**

### 不完全なダウンロードファイルの削除

```bash
# goinfreディレクトリの内容を確認
ls -lh ~/goinfre/

# 各ファイルのサイズを確認
du -sh ~/goinfre/* 2>/dev/null | sort -h
```

**発見された問題:**
- `debian-12.13.0-amd64-netinst.iso`: 空のファイル（0バイト）
- `debian-12.S40ytxo0.13.0-amd64-netinst.iso.part`: 不完全なダウンロード（631MB）

**解決方法:**

```bash
# 不完全なダウンロードファイルと空のISOファイルを削除
rm -f ~/goinfre/debian-12.S40ytxo0.13.0-amd64-netinst.iso.part ~/goinfre/debian-12.13.0-amd64-netinst.iso

# 削除後の確認
ls -lh ~/goinfre/
df -h ~/goinfre | tail -1
```

**結果**: 631MBの容量が解放されました

---

## VirtualBox VM設定

### 推奨設定

| 項目 | 推奨値 | 理由 |
|------|--------|------|
| **RAM** | **3072 MB (3GB)** | ホストの利用可能メモリ（3.0GB）内で安全 |
| **CPU** | **2コア** | 十分な性能で安全（ホストに6コアあり） |
| **EFI** | **有効** | 現代的なOS（Debian 12）に対応 |
| **ハードディスク** | **20-30GB** | 動的割り当て、VDI形式 |

### VM保存場所の設定

**重要**: VMは`~/goinfre`に保存することを推奨

#### 方法1: VirtualBox GUIで設定

1. VirtualBox → 設定 → General → Advanced
2. **Default Machine Folder**: `~/goinfre/VirtualBox VMs` に変更

#### 方法2: コマンドで設定

```bash
# VirtualBoxのデフォルトVMフォルダを変更
VBoxManage setproperty machinefolder ~/goinfre/VirtualBox\ VMs
```

### ハードディスクの設定

1. **「Create a virtual hard disk now」を選択**
2. **ファイルタイプ**: `VDI (VirtualBox Disk Image)`
3. **ストレージ**: `Dynamically allocated`（動的割り当て）
4. **サイズ**: `20.00 GB`（スライダーで調整）
5. **保存場所**: `~/goinfre/VirtualBox VMs/`（容量に余裕がある場所）

**理由:**
- 動的割り当て: 使用分だけディスク容量を使用
- 20GB: Debian OS + Docker + プロジェクトファイルに十分

### システム設定の詳細

#### System → Motherboard
- **Base Memory**: `3072 MB`（スライダーで調整）
- **Boot Order**: ハードディスクを最初に
- **Enable EFI**: ✅ チェックを入れる

#### System → Processor
- **Processor(s)**: `2`（または`4`）
- **Enable PAE/NX**: ✅ チェックを入れる（64-bit OSの場合）

---

## 次のステップ

### 1. VirtualBoxのVM保存場所を設定

```bash
# デフォルトVMフォルダをgoinfreに変更
VBoxManage setproperty machinefolder ~/goinfre/VirtualBox\ VMs

# 確認
VBoxManage list systemproperties | grep "Default machine folder"
```

### 2. Debian ISOイメージのダウンロード

- **URL**: https://www.debian.org/CD/http-ftp/
- **バージョン**: Debian 12 (Bookworm)
- **アーキテクチャ**: amd64
- **タイプ**: `netinst`（ネットワークインストール）または `live`
- **保存先**: `~/goinfre/`（容量に余裕がある場所）

### 3. VMの作成

1. VirtualBoxで「新規」をクリック
2. 以下の設定を適用：
   - **名前**: `Inception-VM`（任意）
   - **タイプ**: Linux
   - **バージョン**: Debian (64-bit)
   - **メモリ**: 3072 MB
   - **ハードディスク**: 新しい仮想ハードディスクを作成（20GB、動的割り当て）
   - **EFI**: 有効

### 4. Debianのインストール

1. VMを起動
2. Debian ISOイメージを選択
3. インストール手順に従う
4. インストール時にDockerをインストールするか、後で手動インストール

### 5. Dockerのインストール（VM内で実行）

```bash
# Debian/Ubuntuの場合
sudo apt-get update
sudo apt-get install -y docker.io docker-compose make git

# ユーザーをdockerグループに追加（sudoなしでdockerを使えるように）
sudo usermod -aG docker $USER

# 再ログイン後、動作確認
docker --version
docker-compose --version
```

---

## トラブルシューティング

### ディスク容量が不足している場合

```bash
# 現在の使用状況を確認
df -h ~
df -h ~/goinfre

# 大きなファイルを探す
du -sh ~/* 2>/dev/null | sort -h | tail -10
du -sh ~/goinfre/* 2>/dev/null | sort -h | tail -10
```

### VirtualBoxのエラーが発生する場合

1. **ディスク容量を確認**: `df -h ~`
2. **VM保存場所をgoinfreに変更**: 上記の手順を参照
3. **VirtualBoxを再起動**

### メモリ不足の場合

```bash
# 実行中のアプリケーションを確認
ps aux --sort=-%mem | head -10

# 不要なアプリケーションを終了
# ブラウザのタブを減らす
# 他のVMが起動していれば停止
```

---

## まとめ

### 重要なポイント

1. **goinfreディレクトリを使用**: 容量に余裕がある（526GB空き）
2. **VM設定**: RAM 3GB、CPU 2コア、EFI有効、20GBディスク
3. **VM保存場所**: `~/goinfre/VirtualBox VMs/`に設定
4. **Debian ISO**: amd64版をダウンロード

### 実行したコマンドまとめ

```bash
# 1. システムリソース確認
free -h
nproc
df -h ~
df -h ~/goinfre

# 2. CPUアーキテクチャ確認
uname -m

# 3. goinfreディレクトリでの作業
cd ~/goinfre
du -sh ~/goinfre/* 2>/dev/null | sort -h
rm -f ~/goinfre/debian-12.S40ytxo0.13.0-amd64-netinst.iso.part ~/goinfre/debian-12.13.0-amd64-netinst.iso

# 4. VirtualBox設定
VBoxManage setproperty machinefolder ~/goinfre/VirtualBox\ VMs
```

これで、Inceptionプロジェクト用のVM環境の準備が完了です。
