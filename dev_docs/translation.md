# Inception 和訳

## Chapter I: Preamble

（前文）

*原文: （該当なし）*

---

## Chapter II: Introduction

このプロジェクトは、Dockerを使用してシステム管理の知識を広げることを目的としています。

*原文: This project aims to broaden your knowledge of system administration by using Docker.*

あなたは、新しい個人用仮想マシン内でそれらを作成しながら、いくつかのDockerイメージを仮想化します。

*原文: You will virtualize several Docker images, creating them in your new personal virtual machine.*

---

## Chapter III: General guidelines

- このプロジェクトは仮想マシン上で行う必要があります。

  *原文: This project needs to be done on a Virtual Machine.*

- プロジェクトの設定に必要なすべてのファイルは、srcsフォルダに配置する必要があります。

  *原文: All the files required for the configuration of your project must be placed in a srcs folder.*

- Makefileも必要で、ディレクトリのルートに配置する必要があります。

  *原文: A Makefile is also required and must be located at the root of your directory.*

- Makefileは、アプリケーション全体をセットアップする必要があります（つまり、docker-compose.ymlを使用してDockerイメージをビルドする必要があります）。

  *原文: It must set up your entire application (i.e., it has to build the Docker images using docker-compose.yml).*

- この課題は、あなたの背景によってはまだ学習していない可能性のある概念を実践することを要求します。

  *原文: This subject requires putting into practice concepts that, depending on your background, you may not have learned yet.*

- したがって、この課題を完了するために役立つ他のものと同様に、Dockerの使用に関するドキュメントを多く読むことをためらわないことをお勧めします。

  *原文: Therefore, we advise you not to hesitate to read a lot of documentation related to Docker usage, as well as anything else you will find helpful in order to complete this assignment.*

---

## Chapter V: Mandatory part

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

## Chapter VI: Readme Requirements

README.mdファイルは、Gitリポジトリのルートに提供する必要があります。

*原文: A README.md file must be provided at the root of your Git repository.*

その目的は、プロジェクトに慣れていない人（同僚、スタッフ、採用担当者など）が、プロジェクトが何であるか、それを実行する方法、トピックに関する詳細情報を見つける場所をすばやく理解できるようにすることです。

*原文: Its purpose is to allow anyone unfamiliar with the project (peers, staff, recruiters, etc.) to quickly understand what the project is about, how to run it, and where to find more information on the topic.*

README.mdには、少なくとも以下を含める必要があります：

*原文: The README.md must include at least:*

- 最初の行は斜体で、次のように記述する必要があります：This project has been created as part of the 42 curriculum by `<login1>[, <login2>[, <login3>[...]]]`。

  *原文: The very first line must be italicized and read: This project has been created as part of the 42 curriculum by `<login1>[, <login2>[, <login3>[...]]].*

- プロジェクトを明確に提示する「Description」セクション。目標と簡単な概要を含みます。

  *原文: A "Description" section that clearly presents the project, including its goal and a brief overview.*

- コンパイル、インストール、および/または実行に関する関連情報を含む「Instructions」セクション。

  *原文: An "Instructions" section containing any relevant information about compilation, installation, and/or execution.*

- トピックに関連する古典的な参照（ドキュメント、記事、チュートリアルなど）をリストし、AIの使用方法の説明を含む「Resources」セクション — どのタスクとプロジェクトのどの部分に使用されたかを指定します。

  *原文: A "Resources" section listing classic references related to the topic (documentation, articles, tutorials, etc.), as well as a description of how AI was used — specifying for which tasks and which parts of the project.*

→ プロジェクトによっては、追加のセクションが必要な場合があります（例：使用例、機能リスト、技術的な選択など）。

*原文: → Additional sections may be required depending on the project (e.g., usage examples, feature list, technical choices, etc.).*

必要な追加は、以下に明示的にリストされます。

*原文: Any required additions will be explicitly listed below.*

- プロジェクトの説明セクションでは、Dockerの使用とプロジェクトに含まれるソースについても説明する必要があります。

  *原文: A Project description section must also explain the use of Docker and the sources included in the project.*

- 主な設計選択、および以下の比較を示す必要があります：

  *原文: It must indicate the main design choices, as well as a comparison between:*

  - 仮想マシン vs Docker

    *原文: Virtual Machines vs Docker*

  - Secrets vs 環境変数

    *原文: Secrets vs Environment Variables*

  - Docker Network vs Host Network

    *原文: Docker Network vs Host Network*

  - Docker Volumes vs Bind Mounts

    *原文: Docker Volumes vs Bind Mounts*

READMEは英語で記述する必要があります。

*原文: Your README must be written in English.*

---

## Chapter VII: Prerequisites for validation

既存の要件に加えて、以下のドキュメントファイルがリポジトリのルートに存在する必要があります。

*原文: In addition to the existing requirements, the following documentation files must be present at the root of your repository.*

それらはMarkdown形式（.md）で記述する必要があります。

*原文: They must be written in Markdown format (.md).*

- USER_DOC.md — ユーザードキュメント

  *原文: USER_DOC.md — User documentation*

- このファイルは、明確で簡単な用語で、エンドユーザーまたは管理者が以下を実行する方法を説明する必要があります：

  *原文: This file must explain, in clear and simple terms, how an end user or administrator can:*

  - スタックによって提供されるサービスを理解する。

    *原文: Understand what services are provided by the stack.*

  - プロジェクトを開始および停止する。

    *原文: Start and stop the project.*

  - ウェブサイトと管理パネルにアクセスする。

    *原文: Access the website and the administration panel.*

  - 資格情報を見つけて管理する。

    *原文: Locate and manage credentials.*

  - サービスが正しく実行されていることを確認する。

    *原文: Check that the services are running correctly.*

- DEV_DOC.md — 開発者ドキュメント

  *原文: DEV_DOC.md — Developer documentation*

- このファイルは、開発者が以下を実行する方法を説明する必要があります：

  *原文: This file must describe how a developer can:*

  - 最初から環境をセットアップする（前提条件、設定ファイル、シークレット）。

    *原文: Set up the environment from scratch (prerequisites, configuration files, secrets).*

  - MakefileとDocker Composeを使用してプロジェクトをビルドおよび起動する。

    *原文: Build and launch the project using the Makefile and Docker Compose.*

  - コンテナとボリュームを管理するための関連コマンドを使用する。

    *原文: Use relevant commands to manage the containers and volumes.*

  - プロジェクトデータが保存される場所と、それがどのように永続化するかを特定する。

    *原文: Identify where the project data is stored and how it persists.*

---

## Chapter VIII: Bonus part

このプロジェクトでは、ボーナス部分はシンプルであることを意図しています。

*原文: For this project, the bonus part is intended to be simple.*

追加のサービスごとにDockerfileを記述する必要があります。

*原文: A Dockerfile must be written for each additional service.*

したがって、各サービスは独自のコンテナ内で実行され、必要に応じて専用のボリュームを持ちます。

*原文: Thus, each service will run inside its own container and will have, if necessary, its dedicated volume.*

**ボーナスリスト：**

*原文: **Bonus list:***

- WordPressウェブサイトのキャッシュを適切に管理するために、**redis cache**を設定します。

  *原文: Set up **redis cache** for your WordPress website in order to properly manage the cache.*

- WordPressウェブサイトのボリュームを指す**FTPサーバー**コンテナを設定します。

  *原文: Set up a **FTP server** container pointing to the volume of your WordPress website.*

- PHP以外の任意の言語でシンプルな静的ウェブサイトを作成します（はい、PHPは除外されます）。

  *原文: Create a simple static website in the language of your choice except PHP (yes, PHP is excluded).*

- たとえば、ショーケースサイトや履歴書を提示するためのサイト。

  *原文: For example, a showcase site or a site for presenting your resume.*

- **Adminer**を設定します。

  *原文: Set up **Adminer**.*

- 有用だと思う任意のサービスを設定します。

  *原文: Set up a service of your choice that you think is useful.*

- 防御中に、選択を正当化する必要があります。

  *原文: During the defense, you will have to justify your choice.*

ボーナス部分を完了するために、追加のサービスを設定する可能性があります。

*原文: To complete the bonus part, you have the possibility to set up extra services.*

この場合、ニーズに合わせてより多くのポートを開くことができます。

*原文: In this case, you may open more ports to suit your needs.*

ボーナス部分は、必須部分が完全に完了した場合にのみ評価されます。

*原文: The bonus part will only be assessed if the mandatory part is completed perfectly.*

完全とは、必須部分が完全に完了し、不具合なく機能することを意味します。

*原文: Perfect means the mandatory part has been fully completed and functions without any malfunctions.*

すべての必須要件を満たしていない場合、ボーナス部分は評価されません。

*原文: If you have not passed ALL the mandatory requirements, your bonus part will not be evaluated at all.*

---

## Chapter IX: Submission and peer-evaluation

通常どおり、Gitリポジトリに課題を提出してください。

*原文: Submit your assignment in your Git repository as usual.*

防御中に評価されるのは、リポジトリ内の作業のみです。

*原文: Only the work inside your repository will be evaluated during the defense.*

フォルダとファイルの名前が正しいことを確認することをためらわないでください。

*原文: Don't hesitate to double-check the names of your folders and files to ensure they are correct.*

評価中、プロジェクトの簡単な変更が時々要求される場合があります。

*原文: During the evaluation, a brief modification of the project may occasionally be requested.*

これには、軽微な動作の変更、記述または書き直す必要がある数行のコード、または簡単に追加できる機能が含まれる場合があります。

*原文: This could involve a minor behaviour change, a few lines of code to write or rewrite, or an easy-to-add feature.*

このステップはすべてのプロジェクトに適用できるわけではありませんが、評価ガイドラインに記載されている場合は、それに備える必要があります。

*原文: While this step may not be applicable to every project, you must be prepared for it if it is mentioned in the evaluation guidelines.*

このステップは、プロジェクトの特定の部分の実際の理解を確認することを目的としています。

*原文: This step is meant to verify your actual understanding of a specific part of the project.*

変更は、選択した任意の開発環境（例：通常のセットアップ）で実行でき、数分以内に実行可能である必要があります — 評価の一部として特定の時間枠が定義されていない限り。

*原文: The modification can be performed in any development environment you choose (e.g., your usual setup), and it should be feasible within a few minutes — unless a specific time frame is defined as part of the evaluation.*

たとえば、関数やスクリプトに小さな更新を加える、表示を変更する、新しい情報を保存するためにデータ構造を調整するなどが求められる場合があります。

*原文: You can, for example, be asked to make a small update to a function or script, modify a display, or adjust a data structure to store new information, etc.*

詳細（範囲、ターゲットなど）は評価ガイドラインで指定され、同じプロジェクトでも評価ごとに異なる場合があります。

*原文: The details (scope, target, etc.) will be specified in the evaluation guidelines and may vary from one evaluation to another for the same project.*
