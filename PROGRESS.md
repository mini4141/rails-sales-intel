# Progress

Cloud window: not started.

## Disk baseline (2026-12-12T19:30Z, before Phase 0)

- Free on C: 41.45 GB. Docker WSL disk `docker_data.vhdx` 7.91 GB.
- `docker system df`: images 3 (2.842 GB), containers 3 (running), local volumes 10 (495.6 MB), build cache 0.
- Containers: roblox-trend-analytics-postgres-1, casebook-embeddings, casebook-vector-db. Networks: bridge, host, none, kind, casebook_default, roblox-trend-analytics_default. No kind clusters.
- Caches: npm cache 2.0 GB, `.terraform.d` 1.8 GB (plugin cache: aws 5.100.0 and 6.74.0, random 3.9.1, archive, azurerm, time), pip cache 147 MB, no gem cache on the host. This project builds in containers, keeps gems in a labelled volume and Helm and Terraform files in the repo (`.local/`, `infra/.terraform`).

## Coverage matrix (SPECS.md section 2)
- [ ] Ruby on Rails API: `api/` -> `logs/rspec.txt`
- [ ] MongoDB data store: Mongoid models -> `logs/mongo-count.txt`
- [ ] Redis and background jobs (Sidekiq): `api/app/jobs` -> `screenshots/02-sidekiq.png`
- [ ] Elasticsearch search: `api/app/search` -> `logs/es-query.txt`
- [ ] React and TypeScript front end: `web/` -> `screenshots/01-search.png`
- [ ] Python service: `scoring/` -> `logs/pytest.txt`
- [ ] REST APIs: `api/` routes -> `logs/rspec.txt`
- [ ] Docker and Kubernetes, Helm: `charts/` -> `logs/helm-lint.txt`
- [ ] Terraform and cloud (GCP mapped to AWS): `infra/` -> `phase2-cloud/resources.txt`
- [ ] Performance and caching: Redis cache, k6 check -> `logs/k6.txt`
- [ ] Monitoring: `observability/` -> `screenshots/03-grafana.png`
- [ ] CI/CD: `.github/workflows` -> `screenshots/04-ci.png`

## Phase 0: scaffold
- [x] Layout, README, PROGRESS, DECISIONS, .gitignore, .gitattributes, .env.example, CI workflow

## Phase 1: local (SPECS.md section 9)
- [ ] `tests/`: RSpec, pytest, Playwright, k6
- [ ] `logs/`: Mongo count, ES query, queue drain
- [ ] `screenshots/01-search.png`, `02-sidekiq.png`, `03-grafana.png`, `04-ci.png`
- [ ] kind runs the Helm chart once
- [ ] `scripts/test-all.sh` green, CI green on `main`

## Phase 2: cloud (SPECS.md section 10)
- [ ] `screenshots/01-cloud-search.png`, `02-cloud-grafana.png`
- [ ] `logs/cloud-import.txt`, `resources.txt`

## Phase 3: destroy (SPECS.md section 11)
- [ ] `destroy.sh` deletes Helm releases and LoadBalancers, empties S3 and ECR, runs `terraform destroy`
- [ ] `verify-destroyed.sh`: no EKS, DocumentDB, ElastiCache, load balancers or volumes

## Phase 4: write-up
- [ ] `docs/PORTFOLIO.md`, `README.md`
