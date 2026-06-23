# Docker Engine アーキテクチャレポート

## 1. Docker Engineの3要素

Docker Engineは以下の3つのコンポーネントで構成される。

### 1.1 Docker Daemon (`dockerd`)

バックグラウンドで動作するプロセス。イメージ、コンテナ、ネットワーク、ボリュームなど、Dockerのリソース全体を管理する本体。

### 1.2 REST API

daemonとの通信インターフェース。CLIや外部ツールは全てこのAPIを経由してdaemonに指示を送る。

### 1.3 Docker CLI (`docker`)

ユーザーが操作するコマンドラインツール。内部的にはREST APIを呼び出してdaemonに命令を送信する。

```
docker CLI → REST API → Docker Daemon (dockerd)
```

CLIはただのクライアントであり、本体はdaemon。APIがその間を繋ぐ。

---

## 2. Docker Daemonの役割

### 2.1 管理対象

daemonは以下の5つのリソースを管理する。

| リソース | 操作 |
|---|---|
| イメージ | pull, build, 保存、レイヤーキャッシュ |
| コンテナ | 作成、起動、停止、削除（ライフサイクル全体） |
| ネットワーク | コンテナ間・外部との通信経路の構築（bridge, host等） |
| ボリューム | データ永続化の仕組みを提供 |
| レジストリ通信 | Docker Hub等へのpush/pull |

### 2.2 内部の仕組み

daemonは直接コンテナを隔離するのではなく、Linuxカーネルの機能を利用する。

- **namespaces**: プロセス、ネットワーク等を分離する。コンテナ内のプロセスはPID 1として見えるが、ホストからは別のPIDで観測できる。
- **cgroups**: CPU・メモリの使用量を制限する。

daemonは「総司令官」であり、カーネル機能と下位ランタイムに処理を委譲する。

---

## 3. containerd / runc の階層構造

### 3.1 全体像

```
docker CLI
  ↓
dockerd (Docker Daemon)
  ↓
containerd
  ↓
runc
  ↓
Linux カーネル (namespaces, cgroups)
```

### 3.2 containerd

Docker Daemonの下で動作するコンテナランタイム。daemonから指示を受け、実際にコンテナの管理を実行する。

担当する処理:

- pullしたイメージをファイルシステムに展開
- コンテナのライフサイクル（作成・起動・停止・削除）の実行
- runcの呼び出し

### 3.3 runc

最下層のランタイム。namespaceやcgroupsを設定し、実際にプロセスを起動する。

### 3.4 なぜ分離されているか

歴史的に、containerdの機能は全てdockerdに内包されていた。この構造には致命的な問題があった。

**旧構造の問題**: dockerdを再起動すると、全コンテナが停止する。

分離による改善:

- dockerdを再起動してもコンテナは生存し続ける
- containerdはDocker以外（Kubernetes等）からも利用可能になった
- 各コンポーネントの責務が明確になった

---

## 4. 実例: dockerd停止時のコンテナ生存

### 4.1 Docker環境の場合

```
dockerd → containerd → コンテナ

dockerd が停止 → コンテナは生存（containerdが維持）
→ dockerd を再起動 → 既存コンテナに再接続して管理再開
```

dockerdが死んでも「別のdaemonが引き継ぐ」のではなく、同じdockerdが再起動して再接続する。

### 4.2 Kubernetes環境の場合

```
kubelet → containerd → コンテナ
```

Kubernetesはdockerdを経由せず、containerdと直接通信する。dockerdは不要。

### 4.3 核心

containerdの分離により、dockerdへの依存が排除された。dockerdは「containerdのクライアントの一つ」に過ぎず、kubeletもまた別のクライアントとして機能する。

---

## 5. 補足: macOSでの挙動

macOSにはLinuxカーネルが存在しないため、Docker Desktopは内部で軽量Linux VMを起動する。

```
macOS (ホスト)
  └─ Docker Desktop
       └─ 軽量 Linux VM  ← containerd, runc はこの中で動作
            └─ コンテナ
```

そのため、macOSから `ps aux | grep containerd` を実行してもプロセスは表示されない。`systemctl` コマンドも存在しない（macOSはlaunchdを使用）。

Linux環境（42のサーバ等）であれば、ホストのTTYから直接 `ps` でcontainerdやdockerdのPIDを確認できる。
