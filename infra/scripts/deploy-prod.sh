#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
INFRA_DIR="${ROOT_DIR}/infra"
ENV_FILE="${INFRA_DIR}/.env.prod"
COMPOSE_FILE="${INFRA_DIR}/docker-compose.prod.yml"

if [[ ! -f "${ENV_FILE}" ]]; then
  echo "Missing ${ENV_FILE}"
  echo "Create it from ${INFRA_DIR}/.env.prod.example first."
  exit 1
fi

echo "[1/5] Build and start backend + nginx..."
docker compose --env-file "${ENV_FILE}" -f "${COMPOSE_FILE}" up -d --build

if [[ "${RUN_DB_INIT:-1}" == "1" ]]; then
  echo "[2/5] Initializing database schema and seed..."
  docker compose --env-file "${ENV_FILE}" -f "${COMPOSE_FILE}" exec -T backend node dist/scripts/dbInit.js
else
  echo "[2/5] Skipping db init (RUN_DB_INIT=${RUN_DB_INIT})"
fi

echo "[3/5] Service status..."
docker compose --env-file "${ENV_FILE}" -f "${COMPOSE_FILE}" ps

echo "[4/5] Backend health..."
curl -fsS http://127.0.0.1/api/v1/health

echo "[5/5] Done."
echo "If nginx is fronting this host directly, check: http://<server-ip>/api/v1/health"
