# Chapter V: Mandatory part

## 課題書

このプロジェクトは、特定のルールの下で異なるサービスで構成される小さなインフラストラクチャを設定することを含みます。

*原文: This project consists of having you set up a small infrastructure composed of different services under specific rules.*

プロジェクト全体は仮想マシン内で行う必要があります。

*原文: The whole project has to be done in a virtual machine.*

docker composeを使用する必要があります。

*原文: You have to use docker compose.*

各Dockerイメージは、対応するサービスと同じ名前である必要があります。

*原文: Each Docker image must have the same name as its corresponding service.*

各サービスは専用のコンテナで実行する必要があります。

*原文: Each service has to run in a dedicated container.*

パフォーマンス上の理由から、コンテナはAlpineまたはDebianの最後から2番目の安定版からビルドする必要があります。

*原文: For performance reasons, the containers must be built either from the penultimate stable version of Alpine or Debian.*

選択はあなた次第です。

*原文: The choice is yours.*

また、サービスごとに独自のDockerfileを記述する必要があります。

*原文: You also have to write your own Dockerfiles, one per service.*

Dockerfileは、Makefileによってdocker-compose.ymlで呼び出される必要があります。

*原文: The Dockerfiles must be called in your docker-compose.yml by your Makefile.*

これは、プロジェクトのDockerイメージを自分でビルドする必要があることを意味します。

*原文: This means you have to build the Docker images of your project yourself.*

そのため、既成のDockerイメージをプルすること、およびDockerHubなどのサービスを使用することは禁止されています（Alpine/Debianはこのルールから除外されます）。

*原文: It is then forbidden to pull ready-made Docker images, as well as using services such as DockerHub (Alpine/Debian being excluded from this rule).*

次に、以下を設定する必要があります：

*原文: You then have to set up:*

- TLSv1.2またはTLSv1.3のみを使用するNGINXを含むDockerコンテナ。

  *原文: A Docker container that contains NGINX with TLSv1.2 or TLSv1.3 only.*

- nginxなしで、WordPress + php-fpm（インストールおよび設定されている必要があります）のみを含むDockerコンテナ。

  *原文: A Docker container that contains WordPress + php-fpm (it must be installed and configured) only, without nginx.*

- nginxなしで、MariaDBのみを含むDockerコンテナ。

  *原文: A Docker container that contains MariaDB only, without nginx.*

- WordPressデータベースを含むボリューム。

  *原文: A volume that contains your WordPress database.*

- WordPressウェブサイトファイルを含む2番目のボリューム。

  *原文: A second volume that contains your WordPress website files.*

- これら2つの永続ストレージには、Docker名前付きボリュームを使用する必要があります。

  *原文: You must use Docker named volumes for these two persistent storages.*

- これらのボリュームにはバインドマウントは許可されていません。

  *原文: Bind mounts are not allowed for these volumes.*

- 両方の名前付きボリュームは、ホストマシンの/home/login/data内にデータを保存する必要があります。

  *原文: Both named volumes must store their data inside /home/login/data on the host machine.*

"login"を学習者のユーザー名に置き換えてください。

*原文: Replace "login" with your learner's username.*

- コンテナ間の接続を確立するdocker-network。

  *原文: A docker-network that establishes the connection between your containers.*

コンテナはクラッシュした場合に再起動する必要があります。

*原文: Your containers have to restart in case of a crash.*

Dockerコンテナは仮想マシンではありません。

*原文: A Docker container is not a virtual machine.*

したがって、実行しようとする際に'tail -f'や類似の方法に基づくハッキーなパッチを使用することは推奨されません。

*原文: Thus, it is not recommended to use any hacky patches based on 'tail -f' and similar methods when trying to run it.*

デーモンの動作方法と、それらを使用することが良いアイデアかどうかについて読んでください。

*原文: Read about how daemons work and whether it's a good idea to use them or not.*

もちろん、network: hostや--linkまたはlinks:の使用は禁止されています。

*原文: Of course, using network: host or --link or links: is forbidden.*

network行はdocker-compose.ymlファイルに存在する必要があります。

*原文: The network line must be present in your docker-compose.yml file.*

コンテナは、無限ループを実行するコマンドで起動してはいけません。

*原文: Your containers must not be started with a command running an infinite loop.*

したがって、これはエントリーポイントとして使用されるコマンド、またはエントリーポイントスクリプトで使用されるコマンドにも適用されます。

*原文: Thus, this also applies to any command used as entrypoint, or used in entrypoint scripts.*

以下は、禁止されているハッキーなパッチのいくつかです：tail -f、bash、sleep infinity、while true。

*原文: The following are a few prohibited hacky patches: tail -f, bash, sleep infinity, while true.*

PID 1とDockerfileを記述するためのベストプラクティスについて読んでください。

*原文: Read about PID 1 and the best practices for writing Dockerfiles.*

- WordPressデータベースには、2人のユーザーが必要で、そのうちの1人は管理者である必要があります。

  *原文: In your WordPress database, there must be two users, one of them being the administrator.*

- 管理者のユーザー名にadmin/Adminまたはadministrator/Administratorを含めることはできません（例：admin、administrator、Administrator、admin-123など）。

  *原文: The administrator's username can't contain admin/Admin or administrator/Administrator (e.g., admin, administrator, Administrator, admin-123, and so forth).*

ボリュームは、Dockerを使用してホストマシンの/home/login/dataフォルダで利用可能になります。

*原文: Your volumes will be available in the /home/login/data folder of the host machine using Docker.*

もちろん、loginをあなたのものに置き換える必要があります。

*原文: Of course, you have to replace the login with yours.*

物事を簡単にするために、ドメイン名をローカルIPアドレスを指すように設定する必要があります。

*原文: To make things simpler, you have to configure your domain name so it points to your local IP address.*

このドメイン名はlogin.42.frである必要があります。

*原文: This domain name must be login.42.fr.*

繰り返しますが、あなた自身のログインを使用する必要があります。

*原文: Again, you have to use your own login.*

たとえば、ログインがwilの場合、wil.42.frはwilのウェブサイトを指すIPアドレスにリダイレクトされます。

*原文: For example, if your login is wil, wil.42.fr will redirect to the IP address pointing to wil's website.*

latestタグは禁止されています。

*原文: The latest tag is prohibited.*

Dockerfileにパスワードが存在してはいけません。

*原文: No password must be present in your Dockerfiles.*

環境変数の使用が必須です。

*原文: It is mandatory to use environment variables.*

また、環境変数を保存するために.envファイルの使用が必須です。

*原文: Also, it is mandatory to use a .env file to store environment variables.*

機密情報を保存するためにDocker secretsを使用することを強く推奨します。

*原文: It is strongly recommended that you use Docker secrets to store any confidential information.*

Gitリポジトリ（適切に設定されたシークレット以外）で見つかった資格情報、APIキー、またはパスワードは、プロジェクトの失敗につながります。

*原文: Any credentials, API keys, or passwords found in your Git repository (outside of properly configured secrets) will result in project failure.*

NGINXコンテナは、TLSv1.2またはTLSv1.3プロトコルを使用して、ポート443のみを介してインフラストラクチャへの唯一のエントリーポイントである必要があります。

*原文: Your NGINX container must be the only entrypoint into your infrastructure via the port 443 only, using the TLSv1.2 or TLSv1.3 protocol.*

---

## 実装のヒント

### ディレクトリ構造

```
Inception/
├── Makefile
├── srcs/
│   ├── docker-compose.yml
│   ├── .env
│   └── requirements/
│       ├── nginx/
│       │   ├── Dockerfile
│       │   ├── conf/
│       │   └── tools/
│       ├── wordpress/
│       │   ├── Dockerfile
│       │   └── tools/
│       └── mariadb/
│           ├── Dockerfile
│           └── tools/
└── secrets/
    ├── db_password.txt
    ├── db_root_password.txt
    └── credentials.txt
```

### Docker Compose設定のポイント

1. **サービス名とイメージ名の一致**
   - `services: nginx:` → `image: nginx` のように一致させる

2. **名前付きボリュームの設定**
   ```yaml
   volumes:
     wordpress_data:
       driver: local
       driver_opts:
         type: none
         o: bind
         device: /home/${USER}/data/wordpress
     mariadb_data:
       driver: local
       driver_opts:
         type: none
         o: bind
         device: /home/${USER}/data/mariadb
   ```

3. **ネットワーク設定**
   ```yaml
   networks:
     inception:
       driver: bridge
   ```

4. **restartポリシー**
   ```yaml
   restart: always
   ```

### NGINX設定

- SSL/TLS証明書の生成（自己署名証明書でOK）
- TLSv1.2またはTLSv1.3のみを許可
- WordPressへのプロキシ設定
- ポート443のみを公開

### WordPress + php-fpm

- WordPressをダウンロードして配置
- php-fpmを正しく設定
- nginxは含めない（NGINXコンテナが処理）

### MariaDB設定

- 初期データベースとユーザーの作成
- 環境変数でパスワードを設定
- Docker secretsを使用

### 環境変数とシークレット

- `.env`ファイルでドメイン名などを管理
- Docker secretsでパスワードを管理
- `.gitignore`に`.env`と`secrets/`を追加

### Makefileの基本構造

```makefile
all: build up

build:
	cd srcs && docker-compose build

up:
	cd srcs && docker-compose up -d

down:
	cd srcs && docker-compose down

clean: down
	docker system prune -af --volumes

re: clean all
```

### PID 1問題の解決

- `tini`や`dumb-init`などのinitシステムを使用
- または、適切なデーモン管理（systemd、supervisordなど）

### ドメイン名の設定

`/etc/hosts`に追加：
```
127.0.0.1 login.42.fr
```

---

## レビュー対策

### よくある質問と回答

1. **Q: なぜ名前付きボリュームを使う必要があるのか？**
   - A: データの永続化と移植性のため。バインドマウントはホストの特定のパスに依存するが、名前付きボリュームはDockerが管理する。

2. **Q: なぜnetwork: hostが禁止されているのか？**
   - A: コンテナ間の分離とセキュリティのため。bridgeネットワークを使用することで、各コンテナは独立したネットワーク空間を持つ。

3. **Q: なぜtail -fやsleep infinityが禁止されているのか？**
   - A: これらはハックであり、適切なデーモン管理ではない。コンテナは本来のプロセスをPID 1として実行すべき。

4. **Q: なぜlatestタグが禁止されているのか？**
   - A: 再現性のため。特定のバージョンを指定することで、同じ環境を再現できる。

### チェックリスト

- [ ] すべてのサービスが専用コンテナで実行されている
- [ ] Dockerfileが各サービスに存在する
- [ ] docker-compose.ymlでnetworkが定義されている
- [ ] restart: alwaysが設定されている
- [ ] 名前付きボリュームが/home/login/dataに保存されている
- [ ] .envファイルが存在し、環境変数が使用されている
- [ ] Docker secretsが使用されている
- [ ] Dockerfileにパスワードが含まれていない
- [ ] latestタグが使用されていない
- [ ] NGINXがポート443のみを公開している
- [ ] TLSv1.2またはTLSv1.3のみが有効
- [ ] WordPress管理者のユーザー名にadmin/administratorが含まれていない
- [ ] 無限ループコマンド（tail -f、bash、sleep infinity、while true）が使用されていない
- [ ] Makefileが存在し、docker-compose.ymlを呼び出している

### 評価時の注意点

1. **動作確認**
   - すべてのコンテナが正常に起動するか
   - WordPressサイトにアクセスできるか
   - HTTPS接続が機能するか
   - データが永続化されているか

2. **セキュリティ**
   - パスワードがGitにコミットされていないか
   - Docker secretsが正しく使用されているか
   - TLS設定が適切か

3. **コード品質**
   - Dockerfileが最適化されているか（マルチステージビルドなど）
   - 不要なパッケージがインストールされていないか
   - 適切なユーザー権限で実行されているか

### よくある失敗パターン

1. **ボリュームのパスが間違っている**
   - `/home/login/data`ではなく`/home/username/data`になっている

2. **network行がdocker-compose.ymlにない**
   - 各サービスに`networks:`セクションが必要

3. **restartポリシーが設定されていない**
   - `restart: always`を各サービスに追加

4. **環境変数が.envファイルにない**
   - docker-compose.ymlで`env_file: .env`を指定

5. **Docker secretsのパスが間違っている**
   - `secrets:`セクションで正しいパスを指定

### デバッグのコツ

```bash
# コンテナのログを確認
docker-compose logs [service_name]

# コンテナ内に入る
docker-compose exec [service_name] sh

# ボリュームの確認
docker volume ls
docker volume inspect [volume_name]

# ネットワークの確認
docker network ls
docker network inspect [network_name]
```
