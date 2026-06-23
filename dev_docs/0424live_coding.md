# 1. コンテナ起動確認
docker compose -f ./srcs/docker-compose.yml ps

# 2. ボリューム確認
docker volume ls
docker volume inspect srcs_mariadb_data

# 3. DB ログイン + テーブル確認（空でない）
docker exec -it mariadb sh -c \
  'mariadb -u"$MARIADB_USER" -p"$(cat /run/secrets/db_password)" wordpress -e "SHOW TABLES;"'

# 4. TLS バージョン実演
openssl s_client -connect localhost:443 -tls1_2 </dev/null 2>&1 \
  | grep -E "Protocol|Cipher|CONNECTED"

# 5. 80 が閉じているか
curl -v http://localhost:80/ 2>&1 | head -5

# 6. HTTPS で WP ページが返るか
curl -sk https://localhost/ | grep "<title>"