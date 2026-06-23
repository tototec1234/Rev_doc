# EvalHub General instructions — 評価開始前にレビュアーがターミナルで手実行（Makefileから実行しない）
# docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null

# みやすさのために冒頭に列挙
.PHONY: all build up up-no-build down down-v re browser curl-https inspect inspect-mariadb inspect-wordpress inspect-nginx
# 変数化（後で管理しやすい）
COMPOSE_FILE = ./srcs/docker-compose.yml
DC = docker compose -f $(COMPOSE_FILE)
BUILDKIT_ENV = DOCKER_BUILDKIT=0 COMPOSE_DOCKER_CLI_BUILD=0
# make -C srcs/vm eval-wp $(DC) up -d

all: up

up:
	$(BUILDKIT_ENV) $(DC) up --detach --build

build:
	$(BUILDKIT_ENV) $(DC) build

up-no-build:
	$(DC) up -d --no-build

down:
	$(DC) down

down-v:
	$(DC) down -v

browser:
	@echo "Try open browser..."
	export DISPLAY=:0 && \
	firefox https://127.0.0.1 || \
	echo "No GUI browser launcher. Use: make curl-https"

curl-https:
	curl --insecure --verbose https://127.0.0.1/index.html


re: down up

inspect:
	@test -n "$(CONTAINER)" || (echo "usage: make inspect CONTAINER=<name>" && exit 1)
	@docker inspect $(CONTAINER) --format 'name={{.Name}} pid={{.State.Pid}} status={{.State.Status}} restart={{.RestartCount}}'


inspect-mariadb:
	@$(MAKE) --no-print-directory inspect CONTAINER=mariadb

inspect-wordpress:
	@$(MAKE) --no-print-directory inspect CONTAINER=wordpress

inspect-nginx:
	@$(MAKE) --no-print-directory inspect CONTAINER=nginx

# # 1. Docker クリーン（EvalHub コマンド手コピペ）
# docker stop $(docker ps -qa); docker rm $(docker ps -qa); docker rmi -f $(docker images -qa); docker volume rm $(docker volume ls -q); docker network rm $(docker network ls -q) 2>/dev/null

# # 2. data ディレクトリ削除（ゼロスタート）
# sudo rm -rf /home/torinoue/data/mariadb
# sudo rm -rf /home/torinoue/data/wordpress

# # 3. 空ディレクトリを再作成（compose の bind mount が要求する）
# mkdir -p /home/torinoue/data/mariadb
# mkdir -p /home/torinoue/data/wordpress

# # 4. clone（空ディレクトリで）
# cd ~
# git clone https://github.com/tototec1234/torinoue_inception.git inception_eval
# cd inception_eval

# # 5. .env・secrets 手作成
# # 6. make upin