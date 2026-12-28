#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

echo "=== Docker Compose Status ==="
docker compose ps

echo
echo "=== Warpgate HTTPS Check ==="

if curl --silent --show-error --insecure \
  --head --max-time 8 \
  https://localhost:8888/ >/dev/null; then
  echo "Warpgate HTTPS listener responded."
else
  echo "No HTTPS response yet."
  echo "Check: docker compose logs warpgate"
fi

echo
echo "=== Linux SSH Check ==="

docker compose exec -T linux-server \
  bash -lc 'ss -lntp | grep ":22 "'

echo
echo "PAM laboratory health check completed."
