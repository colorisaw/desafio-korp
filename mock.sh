#!/usr/bin/env bash
set -euo pipefail

BASE_URL="${BASE_URL:-http://localhost}"
DURATION="${DURATION:-300}"

echo "==> Projeto Korp — mock"
echo "    Gerando tráfego de teste para visualizar painel Grafana:"
echo "        2 reqs/s  → /projeto-korp"
echo "        1 req/10s → /health"
echo "        1 req/90s → /error"
echo "    BASE_URL=${BASE_URL}"
echo "    Rodando por ${DURATION}s."
echo "    Ctrl+C para parar a qualquer momento."
echo

cleanup() {
  echo
  echo "==> Encerrando geradores..."
  # mata todos os processos filhos deste script
  jobs -p | xargs -r kill 2>/dev/null || true
  wait 2>/dev/null || true
  echo "==> Parado."
}
trap cleanup INT TERM EXIT

# ~2 req/s
(
  while true; do
    curl -s -o /dev/null -w '' "${BASE_URL}/projeto-korp" || true
    sleep 0.5
  done
) &

# 1 req / 10s
(
  while true; do
    curl -s -o /dev/null -w '' "${BASE_URL}/health" || true
    sleep 10
  done
) &

# 1 req / 90s
(
  while true; do
    curl -s -o /dev/null -w '' "${BASE_URL}/error" || true
    sleep 90
  done
) &

sleep ${DURATION}