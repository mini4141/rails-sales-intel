#!/usr/bin/env bash
# k6 read load (30 s) against a base url.   scripts/k6.sh <base url> <summary json>
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
url="$(container_url "$1")"; out="$2"
mkdir -p "$(dirname "$out")"
docker run --rm --add-host host.docker.internal:host-gateway --label "$LABEL" -e BASE_URL="$url" \
  -v "$(winpath "$ROOT/tests/load"):/load:ro" -v "$(winpath "$(dirname "$out")"):/out" "$K6_IMAGE" \
  run --quiet --summary-export "/out/$(basename "$out")" /load/search.js
