#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if ! command -v docker >/dev/null 2>&1; then
  echo "ERROR: Docker is not installed."
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "ERROR: Docker Compose v2 is required."
  exit 1
fi

echo "[1/3] Building Linux SSH target..."
docker compose build linux-server

echo
echo "[2/3] Initializing Warpgate..."
echo "Configure:"
echo "  HTTP: 0.0.0.0:8888"
echo "  SSH:  0.0.0.0:2222"
echo "  Session recording: enabled"
echo "  Admin password: choose your own"
echo

docker compose run --rm warpgate setup

echo
echo "[3/3] Starting PAM environment..."
docker compose up -d

echo
echo "Warpgate PAM lab started!"
echo
echo "Open Google Cloud Shell Web Preview"
echo "Select port 8888"
echo "Navigate to /@warpgate/admin"
echo
echo "Configure this SSH target in Warpgate:"
echo "  Name: linux-lab"
echo "  Host: linux-server"
echo "  Port: 22"
echo "  Username: demo"
echo "  Password: WorkshopDemo123!"

docker compose ps
