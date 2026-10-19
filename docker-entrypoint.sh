#!/bin/sh
set -e

: "${DATABASE_PATH:?DATABASE_PATH nao definida}"

data_dir="$(dirname "$DATABASE_PATH")"
mkdir -p "$data_dir"
chown node:node "$data_dir"

# O tail repassa a saida do job aos logs do Docker (/proc/1/fd nao e acessivel ao job).
purge_log=/tmp/purge-old-requests.log
touch "$purge_log"
chown node:node "$purge_log"
tail -F -n 0 "$purge_log" &

# O crond nao repassa o ambiente do container ao job, por isso as variaveis vao na propria linha.
mkdir -p /etc/crontabs
cat > /etc/crontabs/node <<EOF
0 3 * * * DATABASE_PATH=$DATABASE_PATH RETENTION_DAYS=${RETENTION_DAYS:-30} /app/scripts/purge-old-requests.sh >> $purge_log 2>&1
EOF
chmod 0600 /etc/crontabs/node
crond -b -l 8

export HOME=/home/node

# Cria ou atualiza o schema no arquivo SQLite do volume.
su-exec node ./node_modules/.bin/prisma db push

exec su-exec node ./node_modules/.bin/next start -p "${PORT:-3000}"