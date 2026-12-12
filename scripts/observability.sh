#!/usr/bin/env bash
# Prometheus and Grafana (upstream charts) into the "monitoring" namespace of the current cluster.
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
helm repo add prometheus-community https://prometheus-community.github.io/helm-charts --force-update >/dev/null
helm repo add grafana https://grafana.github.io/helm-charts --force-update >/dev/null
helm upgrade --install prometheus prometheus-community/prometheus --version 31.2.0 -n monitoring --create-namespace \
  -f observability/k8s/prometheus-values.yaml --wait --timeout 10m
helm upgrade --install grafana grafana/grafana --version 10.5.15 -n monitoring \
  -f observability/k8s/grafana-values.yaml --set-file dashboards.default.sales-intel.json=observability/grafana/dashboards/sales-intel.json \
  --wait --timeout 10m
