# Inception 評価シート 日本語訳

## 事前確認

不正行為が疑われる場合、評価はここで終了します。報告には「Cheat」フラグを使用してください。この判断は冷静かつ慎重に行い、このボタンは注意して使用してください。

## 予備テスト

- たとえば、情報を保存するためにローカルの `.env` ファイルを使用すること、または Docker secrets を使用することは許可されています。
- 評価中に作成された secrets ファイル以外の場所、または Git リポジトリ内に、認証情報・API キー・パスワードが存在する場合、評価は終了し、採点は 0 になります。
- 評価対象の学習者またはグループがその場にいる場合のみ、ディフェンスを実施できます。これにより、全員が知識を共有して学べます。
- 提出物がない場合、またはファイル・ディレクトリ・ファイル名が間違っている場合、採点は 0 となり、評価プロセスは終了します。
- このプロジェクトでは、評価対象者の作業端末上で Git リポジトリを clone する必要があります。

## 一般指示

- 評価プロセス全体を通して、要件の確認方法や検証方法がわからない場合は、評価対象者に助けてもらってください。
- アプリケーションの設定に必要なすべてのファイルが `srcs` フォルダ内にあることを確認してください。
- `srcs` フォルダはリポジトリのルートに配置されている必要があります。
- リポジトリのルートに `Makefile` があることを確認してください。
- 評価を開始する前に、ターミナルで次のコマンドを実行してください。

```sh
docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null
```

- 次に、ホストにマウントされた volume のデータディレクトリを削除するため、次のコマンドを実行してください。`student_login` は評価対象者の login に置き換えます。

```sh
sudo rm -rf /home/student_login/data/*
```

- `docker-compose.yml` を確認してください。`network: host` または `links:` が含まれていてはいけません。含まれている場合、評価はここで終了します。
- `docker-compose.yml` を確認してください。`network(s)` が定義されている必要があります。定義されていない場合、評価はここで終了します。
- `Makefile` と Docker を使用しているすべてのスクリプトを確認してください。どこにも `--link` が含まれていてはいけません。含まれている場合、評価はここで終了します。
- Dockerfile を確認してください。`ENTRYPOINT` セクション内に `tail -f` またはバックグラウンドで実行されるコマンドがある場合、評価はここで終了します。
- 同様に、スクリプト実行以外の目的で `bash` や `sh` が使われている場合も評価は終了します。例: `nginx & bash`、`bash`
- Dockerfile を確認してください。コンテナは Alpine または Debian のひとつ前の安定版からビルドされている必要があります。
- entrypoint がスクリプトの場合、例: `ENTRYPOINT ["sh", "my_entrypoint.sh"]`、`ENTRYPOINT ["bash", "my_entrypoint.sh"]`、そのスクリプト内でプログラムをバックグラウンド実行していないことを確認してください。例: `nginx & bash`
- リポジトリ内のすべてのスクリプトを確認してください。無限ループを実行しているものがないことを確認してください。禁止コマンド例: `sleep infinity`、`tail -f /dev/null`、`tail -f /dev/random`
- `Makefile` を実行してください。

## Mandatory Part

このプロジェクトでは、Docker Compose を使用して複数のサービスからなる小規模なインフラを構築します。以下のすべての項目が正しいことを確認してください。

## Activity Overview

評価対象者は、次の内容を簡単な言葉で説明できる必要があります。

- Docker と Docker Compose の仕組み
- Docker Compose で使用する Docker image と、Docker Compose なしで使用する Docker image の違い
- VM と比較した Docker の利点
- このプロジェクトで要求されているディレクトリ構成の妥当性。例は subject の PDF ファイルに記載されています。

## README Check

- リポジトリのルートに `README.md` が存在することを確認してください。
- 1 行目は、指定された形式に従っている必要があります。

```md
*This project has been created as part of the 42 curriculum by <login...>*
```

- `README.md` には、少なくとも次の必須セクションが含まれている必要があります。
  - `Description`
  - `Instructions`
  - `Resources`
- `Resources` には AI をどのように使用したかの説明が必要です。
- これらの要素がひとつでも欠けている場合、評価はここで終了します。

## Documentation Check

- リポジトリのルートに `USER_DOC.md` と `DEV_DOC.md` の両方が存在することを確認してください。
- `USER_DOC.md` には、エンドユーザーまたは管理者向けの基本的な利用手順が記載されている必要があります。
  - stack の起動・停止
  - Web サイトと管理画面へのアクセス
  - 認証情報の管理
  - 基本的な確認方法
- `DEV_DOC.md` には、開発者向けの手順が記載されている必要があります。
  - 前提条件
  - セットアップ
  - `Makefile` の使い方
  - Docker Compose コマンド
  - データ永続化
- いずれかのファイルが存在しない、または空の場合、レビューはここで終了します。

## Simple Setup

- NGINX が 443 番ポートのみでアクセス可能であることを確認してください。確認後、ページを開いてください。
- SSL/TLS 証明書が使用されていることを確認してください。
- WordPress サイトが正しくインストール・設定されていることを確認してください。WordPress のインストール画面が表示されてはいけません。
- アクセスするには、ブラウザで `https://login.42.fr` を開きます。`login` は評価対象者の login に置き換えます。
- `http://login.42.fr` ではサイトにアクセスできてはいけません。
- 期待通りに動作しないものがある場合、評価プロセスはここで終了します。

## Docker Basics

- まず Dockerfile を確認してください。サービスごとに 1 つの Dockerfile が必要です。
- Dockerfile が空でないことを確認してください。Dockerfile が空、または存在しない場合、評価プロセスはここで終了します。
- 評価対象者が自分で Dockerfile を書き、自分で Docker image をビルドしていることを確認してください。
- 既製の image を使用すること、または DockerHub などのサービスを使用することは禁止されています。
- すべてのコンテナが Alpine または Debian のひとつ前の安定版からビルドされていることを確認してください。
- Dockerfile が `FROM alpine:X.X.X`、`FROM debian:XXXXX`、またはその他の local image で始まっていない場合、評価プロセスはここで終了します。
- Docker image の名前は、対応する service と同じである必要があります。異なる場合、評価プロセスはここで終了します。
- `Makefile` により、Docker Compose 経由ですべての service がセットアップされていることを確認してください。
- つまり、コンテナが Docker Compose を使用してビルドされ、クラッシュが発生していない必要があります。そうでない場合、評価プロセスは終了します。

## NGINX with SSL/TLS

- Dockerfile が存在することを確認してください。
- `docker compose ps` コマンドを使用し、コンテナが作成されていることを確認してください。必要であれば `-p` フラグの使用は許可されています。
- HTTP、つまり 80 番ポートで service にアクセスし、接続できないことを確認してください。
- ブラウザで `https://login.42.fr/` を開いてください。`login` は評価対象者の login に置き換えます。
- 表示されるページは、設定済みの WordPress サイトである必要があります。WordPress のインストール画面が表示されてはいけません。
- TLS v1.2 または TLS v1.3 の証明書を使用することは必須であり、それを実演する必要があります。
- SSL/TLS 証明書は認証済みである必要はありません。自己署名証明書の警告が表示される場合があります。
- 上記のいずれかが明確に説明されていない、または正しくない場合、評価プロセスはここで終了します。

## WordPress with php-fpm and Its Volume

- Dockerfile が存在することを確認してください。
- Dockerfile 内に NGINX が含まれていないことを確認してください。
- `docker compose ps` コマンドを使用し、コンテナが作成されていることを確認してください。必要であれば `-p` フラグの使用は許可されています。
- Volume が存在することを確認してください。確認するには、次のコマンドを実行します。

```sh
docker volume ls
docker volume inspect <volume_name>
```

- 標準出力の結果に `/home/login/data/` という path が含まれていることを確認してください。`login` は評価対象者の login に置き換えます。
- 利用可能な WordPress user を使ってコメントを追加できることを確認してください。
- administrator account でサインインし、Administration dashboard にアクセスしてください。
- Admin username には `admin` または `Admin` が含まれていてはいけません。例: `admin`、`administrator`、`Admin-login`、`admin-123` など
- Administration dashboard からページを編集してください。
- Web サイト上で、そのページが更新されていることを確認してください。
- 上記のいずれかが正しくない場合、評価プロセスはここで終了します。

## MariaDB and Its Volume

- Dockerfile が存在することを確認してください。
- Dockerfile 内に NGINX が含まれていないことを確認してください。
- `docker compose ps` コマンドを使用し、コンテナが作成されていることを確認してください。必要であれば `-p` フラグの使用は許可されています。
- Volume が存在することを確認してください。確認するには、次のコマンドを実行します。

```sh
docker volume ls
docker volume inspect <volume_name>
```

- 標準出力の結果に `/home/login/data/` という path が含まれていることを確認してください。`login` は評価対象者の login に置き換えます。
- 評価対象者は、データベースへのログイン方法を説明できる必要があります。
- データベースが空でないことを確認してください。
- 上記のいずれかが正しくない場合、評価プロセスはここで終了します。

## Persistence

この部分はかなり単純です。仮想マシンを再起動してください。再起動後、Docker Compose を再度起動します。

その後、すべてが正常に機能しており、WordPress と MariaDB の両方が設定済みであることを確認してください。先ほど WordPress サイトに加えた変更が残っている必要があります。

上記のいずれかが正しくない場合、評価プロセスはここで終了します。

## Configuration Modification

- ディフェンス中、評価者は評価対象者に対して、ひとつの service の設定変更を依頼する必要があります。例: 使用している port を変更する。
- どの service を選ぶか、どの新しい port にするかは評価者が自由に決められます。ただし、その port はシステム上で利用可能である必要があります。
- 変更後、評価対象者はプロジェクトを rebuild し、restart する必要があります。
- service は新しい設定でもアクセス可能かつ正常に機能し続ける必要があります。
- 変更を実施できない場合、または service が動作しなくなった場合、評価はここで終了します。
