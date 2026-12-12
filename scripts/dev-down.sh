#!/usr/bin/env bash
# Stop the local stack. Data volumes stay; scripts/clean-local.sh removes everything.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
docker compose down
log "local stack stopped"
