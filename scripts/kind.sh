#!/usr/bin/env bash
# Phase 1: install the Helm chart once on kind (MongoDB and Redis in the cluster), run an import
# through it, save the log, then delete the cluster.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
CLUSTER=rsi
export KUBECONFIG="$(winpath "$ROOT/.local/kubeconfig-kind")"
OUT=proof/phase1-local/logs/kind-helm.txt
mkdir -p .local "$(dirname "$OUT")"
trap '[ -n "${PF:-}" ] && kill "$PF" 2>/dev/null; kind delete cluster --name "$CLUSTER" --kubeconfig "$KUBECONFIG" >/dev/null 2>&1 || true' EXIT
{
  echo "# $(date -u +%FT%TZ) kind cluster '$CLUSTER', chart charts/sales-intel"
  kind create cluster --name "$CLUSTER" --kubeconfig "$KUBECONFIG" --wait 180s
  docker compose build -q api scoring web
  # Only our single-platform images: kind imports --all-platforms, which fails for multi-arch images
  # from Docker Desktop's store. The node pulls the official images itself (removed with the cluster).
  kind load docker-image --name "$CLUSTER" rsi-api:local rsi-scoring:local rsi-web:local >/dev/null
  helm upgrade --install sales-intel charts/sales-intel --wait --timeout 10m
  echo; helm list
  echo; kubectl get pods,svc,pvc -o wide
  kubectl port-forward svc/web 18089:80 >/dev/null 2>&1 & PF=$!
  wait_for "web port-forward" 30 curl -sf http://localhost:18089/api/healthz
  echo; echo "# health through the web service"; curl -s http://localhost:18089/api/healthz; echo
  echo; bash scripts/seed.sh http://localhost:18089
  sleep 2
  echo; echo "# GET /api/contacts?q=Northwind&min_score=60&size=3"
  curl -s "http://localhost:18089/api/contacts?q=Northwind&min_score=60&size=3" | python -m json.tool
  echo; echo "# sidekiq log (JSON), last lines"
  kubectl logs deploy/sidekiq --tail=3
} 2>&1 | tee "$OUT"
