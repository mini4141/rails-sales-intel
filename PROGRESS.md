# Progress

Cloud window: not started.

## Disk baseline (2026-12-12T19:30Z, before Phase 0)

- Free on C: 41.45 GB. Docker WSL disk `docker_data.vhdx` 7.91 GB.
- `docker system df`: images 3 (2.842 GB), containers 3 (running), local volumes 10 (495.6 MB), build cache 0.
- Containers: roblox-trend-analytics-postgres-1, casebook-embeddings, casebook-vector-db. Networks: bridge, host, none, kind, casebook_default, roblox-trend-analytics_default. No kind clusters.
- Caches: npm cache 2.0 GB, `.terraform.d` 1.8 GB (plugin cache: aws 5.100.0 and 6.74.0, random 3.9.1, archive, azurerm, time), pip cache 147 MB, no gem cache on the host. This project builds in containers, keeps gems in a labelled volume and Helm and Terraform files in the repo (`.local/`, `infra/.terraform`).

## Coverage matrix (SPECS.md section 2)
Terraform row is ticked with Phase 2 (resources.txt).
- [x] Ruby on Rails API: `api/` -> `logs/rspec.txt`
- [x] MongoDB data store: Mongoid models -> `logs/mongo-count.txt`
- [x] Redis and background jobs (Sidekiq): `api/app/jobs` -> `screenshots/02-sidekiq.png`
- [x] Elasticsearch search: `api/app/search` -> `logs/es-query.txt`
- [x] React and TypeScript front end: `web/` -> `screenshots/01-search.png`
- [x] Python service: `scoring/` -> `logs/pytest.txt`
- [x] REST APIs: `api/` routes -> `logs/rspec.txt`
- [x] Docker and Kubernetes, Helm: `charts/` -> `logs/helm-lint.txt`
- [ ] Terraform and cloud (GCP mapped to AWS): `infra/` -> `phase2-cloud/resources.txt`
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
- [ ] `screenshots/01-cloud-search.png`, `02-cloud-grafana.png`
- [ ] `logs/cloud-import.txt`, `resources.txt`

## Phase 3: destroy (SPECS.md section 11)
- [ ] `destroy.sh` deletes Helm releases and LoadBalancers, empties S3 and ECR, runs `terraform destroy`
- [ ] `verify-destroyed.sh`: no EKS, DocumentDB, ElastiCache, load balancers or volumes

## Phase 4: write-up
- [ ] `docs/PORTFOLIO.md`, `README.md`
