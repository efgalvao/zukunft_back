#!/bin/sh
set -e

# Remove um server.pid que possa ter sobrado na imagem/volume
rm -f /app/tmp/pids/server.pid

if [ "$RAILS_ENV" = "production" ]; then
  if [ -z "$DATABASE_URL" ] && [ -z "$DB_HOST" ] && [ -z "$PGHOST" ]; then
    echo "[entrypoint] ERRO: defina DATABASE_URL (ou PGHOST/DB_HOST) para conectar no banco" >&2
    exit 1
  fi

  if [ -z "$JWT_SECRET_KEY" ]; then
    echo "[entrypoint] ERRO: JWT_SECRET_KEY nao definido (devise-jwt usa essa chave para assinar os tokens)" >&2
    exit 1
  fi

  if [ -z "$SECRET_KEY_BASE" ] && [ -z "$RAILS_MASTER_KEY" ]; then
    echo "[entrypoint] ERRO: defina SECRET_KEY_BASE ou RAILS_MASTER_KEY" >&2
    exit 1
  fi
fi

# Cria o banco se nao existir e roda as migrations pendentes.
# As migrations deste repositorio sao idempotentes, portanto isso tambem
# regulariza bancos legados que ficaram com schema_migrations fora de sincronia.
echo "[entrypoint] Preparando o banco (db:prepare)..."
bundle exec rails db:prepare

echo "[entrypoint] Iniciando: $*"
exec "$@"
