# VirtualBox クリップボード共有 トラブルシューティング

日付: 2026-04-26

## 症状

- VirtualBox GUI 経由でホスト↔ゲスト間のクリップボード共有が突然効かなくなった
- 設定は `--clipboard bidirectional` になっている

## 原因

### 直接原因

`vboxadd-service` が失敗状態になり、`VBoxClient --clipboard` プロセスが起動していなかった。

### 根本原因：Guest Additions バージョン競合

| 項目 | バージョン |
|-----|---------|
| ホストの VirtualBox | 7.0.26 |
| ISO インストール済み Guest Additions | 7.0.26（`/opt/VBoxGuestAdditions-7.0.26/`） |
| apt でインストールした Guest Additions | 6.1.50（**古い・競合**） |

クリップボードが壊れる前に `sudo apt install --reinstall virtualbox-guest-utils virtualbox-guest-x11` を実行したことで、6.1.50 のバイナリが 7.0.26 の環境を上書きし `vboxadd-service` が起動不能になった。

## 解決手順

### Step 1: apt の古いパッケージを削除（VM 内）

```bash
sudo apt remove virtualbox-guest-utils virtualbox-guest-x11
```

### Step 2: カーネルモジュールがロードされているか確認（VM 内）

```bash
lsmod | grep vbox
# vboxguest と vboxvideo が表示されれば OK
```

### Step 3: VBoxClient を手動起動（VM 内デスクトップターミナル）

```bash
VBoxClient --clipboard &
```

これだけでクリップボード共有が復活する。`vboxadd-service` が失敗していても、`vboxguest` カーネルモジュールがロードされていれば `VBoxClient` 単体で動作する。

### Step 4: 動作確認

```bash
ps aux | grep VBoxClient
# VBoxClient --clipboard プロセスが見えれば OK
```

ホスト→VM、VM→ホストでコピペを試して確認。

## 恒久対応：ログイン時に自動起動させる

デスクトップ環境の「スタートアップアプリケーション」に以下を追加するか、`~/.profile` や `~/.bashrc` に記述：

```bash
# ~/.profile に追加（X セッション起動時のみ実行）
if [ -n "$DISPLAY" ]; then
    VBoxClient --clipboard &
    VBoxClient --display &
fi
```

## 教訓

- `apt install virtualbox-guest-*` は **ISO インストール済み Guest Additions と競合する**
- ホストの VirtualBox バージョンを先に確認してから対処する
  ```bash
  # ホスト側
  VBoxManage --version
  # ゲスト側（ISO インストール時）
  ls /opt/ | grep VBox
  ```
- バージョンが一致していれば apt パッケージは使わない

## 参考

- VirtualBox Guest Additions 公式: https://www.virtualbox.org/manual/ch04.html
- `VBoxClient` は `vboxadd-service` なしで単体動作可能（`vboxguest` モジュールが必要）
