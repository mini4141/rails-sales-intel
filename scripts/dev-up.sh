#!/usr/bin/env bash
# Start the local stack (Docker Compose) and seed it when it is empty.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
docker compose up -d --build --wait
log "page $LOCAL_URL  api http://localhost:13300  sidekiq $LOCAL_URL/sidekiq  grafana http://localhost:13030  prometheus http://localhost:19099"
if [ "$(curl -sf "$LOCAL_URL/api/stats" | python -c 'import json,sys; print(json.load(sys.stdin)["contacts"])')" = 0 ]; then
  bash scripts/seed.sh
fi
