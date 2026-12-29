#!/usr/bin/env bash
# Build and replace the portfolio container, then verify the deployed site.
set -Eeuo pipefail
IMAGE="${1:-mysite:1.0}"
CONTAINER="${2:-portfolio-site}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
if [[ ! -f "$ROOT/Dockerfile" || ! -d "$ROOT/site" ]]; then echo "Error: Dockerfile or site directory missing" >&2; exit 2; fi
if ! command -v docker >/dev/null 2>&1; then echo "Error: Docker is not installed" >&2; exit 3; fi
cd "$ROOT"
docker build -t "$IMAGE" . || { echo "Error: image build failed" >&2; exit 4; }
if docker container inspect "$CONTAINER" >/dev/null 2>&1; then docker stop "$CONTAINER" >/dev/null || true; docker rm "$CONTAINER" >/dev/null || { echo "Error: old container could not be removed" >&2; exit 5; }; fi
docker run -d --name "$CONTAINER" --restart unless-stopped -p 80:80 "$IMAGE" >/dev/null || { echo "Error: container start failed" >&2; exit 6; }
sleep 2
"$ROOT/scripts/healthcheck.sh" || { echo "Error: deployment health check failed" >&2; exit 7; }
echo "Deployment successful: $CONTAINER using $IMAGE"
