#!/usr/bin/env bash
# Playwright test of the search page, from the official Playwright image.
#   scripts/e2e.sh <base url> <report dir>
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
url="$(container_url "$1")"; out="$2"
mkdir -p "$out"
docker run --rm --add-host host.docker.internal:host-gateway --label "$LABEL" -e BASE_URL="$url" \
  -v "$(winpath "$ROOT/tests/e2e"):/e2e:ro" -v "$(winpath "$out"):/out" "$PLAYWRIGHT_IMAGE" \
  sh -c 'mkdir -p /tmp/pw && cd /tmp/pw && npm init -y >/dev/null && npm i --silent @playwright/test@1.49.1 >/dev/null &&
         cp /e2e/*.ts . && npx playwright test --config playwright.config.ts'
