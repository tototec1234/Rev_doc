#!/bin/bash
sudo apt-get update

sudo apt-get install ca-certificates curl -y
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
# sudo curl -fsSL	https://download.docker.com/linux/debian/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc

sudo tee /etc/apt/sources.list.d/docker.sources <<DOCKER
Types: deb
URIs: https://download.docker.com/linux/ubuntu
# URIs: https://download.docker.com/linux/debian
Suites: $(. /etc/os-release && echo "${UBUNTU_CODENAME:-$VERSION_CODENAME}")
# Suites: $(. /etc/os-release && echo "$VERSION_CODENAME")
Components: stable
Signed-By: /etc/apt/keyrings/docker.asc
DOCKER

sudo apt-get update
sudo apt-get install docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin -y
sudo apt-get install make -y
sudo usermod -aG docker vagrant

sudo mkdir -p /etc/docker
echo '{"dns":["8.8.8.8","1.1.1.1"]}' | sudo tee /etc/docker/daemon.json
sudo systemctl restart docker

sudo -- sh -c "echo '127.0.0.1 torinoue.42.fr' >> /etc/hosts"
sudo mkdir -p /home/torinoue/data/mariadb /home/torinoue/data/wordpress
sudo chown -R vagrant:vagrant /home/torinoue/data

# bento/debian-12 の既定ユーザーは vagrant。torinoue ユーザーが無いので chown が失敗し、provision 全体が非 0 終了する（set -e 相当でなくても Vagrant はエラー扱い）。
# タスク 0-4 のスコープ（Spike1 の restart 発火確認）では、/home/torinoue/data はそもそも使わない。今は この 2 行をコメントアウトが最小手。compose 実行まで進めるときに useradd torinoue 等を追加する