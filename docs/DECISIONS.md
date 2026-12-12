# Decisions

One line each: date, decision, reason.

- 2026-12-13: AWS profile is the shared `deployer` (CLAUDE.md names a per-project profile); the operations guide uses one shared profile for all AWS projects.
- 2026-12-13: Ruby, Python, Node, Playwright and k6 all run in containers (official images, Ruby 3.3.14 from `ruby:3.3-slim-bookworm`); no host toolchain installed. Gem, pip and npm caches live in labelled Docker volumes or inside images.
- 2026-12-13: Terraform providers pinned to aws 6.74.0 and random 3.9.1 (already in the plugin cache). No tls provider: IAM ignores the OIDC thumbprint for EKS issuers, so a fixed placeholder thumbprint is used.
- 2026-12-13: `connection_pool` pinned to 2.x and `json` to 2.x: Rails 7.1's Redis cache store and JSON encoder use APIs that connection_pool 3 and json 3 removed.
- 2026-12-13: Sidekiq metrics: each process keeps its own Prometheus registry; the Sidekiq process serves it on :9394 (WEBrick thread), and queue gauges come from Redis at scrape time in the API. The job class label is `worker`, because `job` is Prometheus's own target label.
- 2026-12-13: Import files: S3 when `IMPORT_BUCKET` is set (EKS, IRSA credentials), otherwise a shared volume (Compose) or a ReadWriteOnce PVC on the single kind node. No S3 stand-in: SPECS F1 names "a volume locally".
- 2026-12-13: Elasticsearch runs as one pod from the official image (Elastic's Helm charts are retired), single-node discovery, no mmap, emptyDir data; the index is rebuilt from MongoDB if lost.
- 2026-12-13: Prometheus and Grafana on EKS from the upstream charts (prometheus-community/prometheus 31.2.0, grafana/grafana 10.5.15); Compose uses the same dashboard JSON.
- 2026-12-13: kind loads only the project's own images; the node pulls the official images itself (`kind load` imports all platforms, which fails for multi-arch images from Docker Desktop's store).
- 2026-12-13: Host ports 13300 (API), 18088 (page), 19200 (ES), 19099 (Prometheus), 13030 (Grafana): 3000 and 8080 are taken by other local apps.
- 2026-12-13: Public endpoint is a classic load balancer from the web Service (in-tree EKS controller), no AWS Load Balancer Controller needed for one service.
- 2026-12-13: DocumentDB swapped for MongoDB 7.0 as a pod on EKS: the AWS account's organization SCP explicitly denies `rds:CreateDBCluster`. The DocumentDB Terraform (cluster, instance, subnet group, VPC-only security group) is kept behind `enable_documentdb` (default false); the image carries the RDS CA bundle and the URI options DocumentDB needs (`tls`, `replicaSet=rs0`, `retryWrites=false`), so enabling it is one variable and one Helm value. Nothing in the code uses a feature DocumentDB lacks (bulk insert, `$inc` with find-and-modify, `$group`/`$avg`).
- 2026-12-13: Prometheus on EKS needs `scrape_timeout: 4s` with the 5 s scrape interval (Prometheus 3 refuses a timeout above the interval).
