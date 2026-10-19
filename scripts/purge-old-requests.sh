#!/usr/bin/env bash
set -euo pipefail

: "${DATABASE_PATH:?DATABASE_PATH nao definida}"
retention_days="${RETENTION_DAYS:-30}"

if [[ ! "$retention_days" =~ ^[1-9][0-9]*$ ]]; then
  echo "RETENTION_DAYS invalido: $retention_days" >&2
  exit 1
fi

# O timeout evita falha caso a aplicacao esteja escrevendo no banco no mesmo instante.
deleted=$(sqlite3 -cmd ".timeout 5000" "$DATABASE_PATH" \
  "DELETE FROM \"Request\" WHERE julianday(\"dataInclusao\") < julianday('now', '-${retention_days} days'); SELECT changes();")

echo "$(date -u +%Y-%m-%dT%H:%M:%SZ) purge-old-requests: ${deleted} requisicao(oes) com mais de ${retention_days} dias removida(s)."