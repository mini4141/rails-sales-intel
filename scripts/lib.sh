#!/usr/bin/env bash
# Shared helpers. Source from other scripts.
set -euo pipefail
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
export ROOT
cd "$ROOT"
[ -f .env ] || cp .env.example .env

export PROJECT=rails-sales-intel
export LABEL="project=$PROJECT"
export MSYS_NO_PATHCONV=1 MSYS2_ARG_CONV_EXCL='*'   # keep container paths untouched under Git Bash
# Helm caches stay in the repo (.local is removed at cleanup).
export HELM_CACHE_HOME="$ROOT/.local/helm/cache" HELM_CONFIG_HOME="$ROOT/.local/helm/config" HELM_DATA_HOME="$ROOT/.local/helm/data"
export LOCAL_URL="${LOCAL_URL:-http://localhost:18088}"
export PLAYWRIGHT_IMAGE=mcr.microsoft.com/playwright:v1.49.1-noble K6_IMAGE=grafana/k6:1.4.2

log() { printf '[%s] %s\n' "$(date -u +%H:%M:%S)" "$*"; }
# Windows path for docker bind mounts and Windows CLIs under Git Bash, unchanged on Linux.
winpath() { if command -v cygpath >/dev/null; then cygpath -m "$1"; else echo "$1"; fi; }
wait_for() { # description, tries (2 s apart), command...
  local what="$1" tries="$2"; shift 2
  for _ in $(seq 1 "$tries"); do "$@" >/dev/null 2>&1 && return 0; sleep 2; done
  echo "timeout waiting for $what" >&2; return 1
}
# Containers reach a URL on this PC as host.docker.internal.
container_url() { echo "$1" | sed -E 's#//(localhost|127\.0\.0\.1)#//host.docker.internal#'; }
# Cloud scripts replace this with a real redaction filter.
redact() { cat; }
