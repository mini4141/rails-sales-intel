# Progress

Cloud window: started 2026-12-12T20:30:06Z (first resource created by `scripts/deploy.sh`), hard limit 2 hours. Destroy finished 2026-12-12T21:13:12Z (43 minutes); `verify-destroyed.sh` exit 0.

## Disk baseline (2026-12-12T19:30Z, before Phase 0)

- Free on C: 41.45 GB. Docker WSL disk `docker_data.vhdx` 7.91 GB.
- `docker system df`: images 3 (2.842 GB), containers 3 (running), local volumes 10 (495.6 MB), build cache 0.
- Containers: roblox-trend-analytics-postgres-1, casebook-embeddings, casebook-vector-db. Networks: bridge, host, none, kind, casebook_default, roblox-trend-analytics_default. No kind clusters.
- Caches: npm cache 2.0 GB, `.terraform.d` 1.8 GB (plugin cache: aws 5.100.0 and 6.74.0, random 3.9.1, archive, azurerm, time), pip cache 147 MB, no gem cache on the host. This project builds in containers, keeps gems in a labelled volume and Helm and Terraform files in the repo (`.local/`, `infra/.terraform`).

## Coverage matrix (SPECS.md section 2)
- [x] Ruby on Rails API: `api/` -> `logs/rspec.txt`
- [x] MongoDB data store: Mongoid models -> `logs/mongo-count.txt`
- [x] Redis and background jobs (Sidekiq): `api/app/jobs` -> `screenshots/02-sidekiq.png`
- [x] Elasticsearch search: `api/app/search` -> `logs/es-query.txt`
- [x] React and TypeScript front end: `web/` -> `screenshots/01-search.png`
- [x] Python service: `scoring/` -> `logs/pytest.txt`
- [x] REST APIs: `api/` routes -> `logs/rspec.txt`
- [x] Docker and Kubernetes, Helm: `charts/` -> `logs/helm-lint.txt`
- [x] Terraform and cloud (GCP mapped to AWS): `infra/` -> `phase2-cloud/resources.txt`
- [x] Performance and caching: Redis cache, k6 check -> `logs/k6.txt`
- [x] Monitoring: `observability/` -> `screenshots/03-grafana.png`
- [x] CI/CD: `.github/workflows` -> `screenshots/04-ci.png`

## Phase 0: scaffold
- [x] Layout, README, PROGRESS, DECISIONS, .gitignore, .gitattributes, .env.example, CI workflow

## Phase 1: local (SPECS.md section 9)
Done 2026-12-12 at add7533: test-all green (RSpec 8, pytest 3, TypeScript build, helm lint, terraform validate, Playwright, k6), CI green (5 jobs), kind install and import ok. Headline: 500 contacts imported, scored, indexed and searchable in 8 s (kind: 17 s). k6: 301 searches, 0 failed, p95 27 ms, 93% Redis cache hits.
- [x] `tests/`: RSpec, pytest, Playwright, k6
- [x] `logs/`: Mongo count, ES query, queue drain
- [x] `screenshots/01-search.png`, `02-sidekiq.png`, `03-grafana.png`, `04-ci.png`
- [x] kind runs the Helm chart once
- [x] `scripts/test-all.sh` green, CI green on `main`

## Phase 2: cloud (SPECS.md section 10)
DocumentDB could not be created: the account's organization SCP explicitly denies `rds:CreateDBCluster`. MongoDB 7.0 ran as a pod on EKS (same driver); the DocumentDB Terraform stays behind `enable_documentdb` (docs/DECISIONS.md). First Prometheus install failed (scrape timeout above the 5 s interval), fixed and reinstalled. Cloud proof complete: 500 contacts in 10 s, CSV in S3 through IRSA, Redis on ElastiCache, k6 and Playwright green on the public endpoint. The cloud import log is `logs/cloud-import.txt`; screenshots are named `cloud-01-search.png`, `cloud-02-sidekiq.png`, `cloud-03-grafana.png`.
- [x] `screenshots/01-cloud-search.png`, `02-cloud-grafana.png`
- [x] `logs/cloud-import.txt`, `resources.txt`

## Phase 3: destroy (SPECS.md section 11)
- [x] `destroy.sh` deletes Helm releases and LoadBalancers, empties S3 and ECR, runs `terraform destroy`
- [x] `verify-destroyed.sh`: no EKS, DocumentDB, ElastiCache, load balancers or volumes

## Phase 4: write-up
- [x] `docs/PORTFOLIO.md`, `README.md`

## Disk cleanup (2026-12-12T21:25Z)
- Removed: compose containers, volumes and network, 3 anonymous volumes from this run, the `rsi-gems` volume, every image the project built or pulled (app images, mongo, redis, Elasticsearch, Prometheus, Grafana, k6, Playwright, kindest/node, ruby, python, node) and their dangling layers, build cache, `.local/`, `.env`, `infra/.terraform`, tfstate, Playwright HTML reports. kind cluster deleted by `scripts/kind.sh`.
- Docker back to baseline: images 3 (2.842 GB), containers 3, volumes 10, same networks, no kind clusters. npm cache 2.0 GB, pip cache 147 MB and the Terraform plugin cache unchanged.
- Free space 26.02 GB vs baseline 41.45 GB: the gap is the Docker WSL disk (`docker_data.vhdx` 24.25 GB, 7.91 GB at baseline). Compaction pending the owner's approval.
