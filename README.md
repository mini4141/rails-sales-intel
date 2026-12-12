# Rails Sales Intel

[![ci](https://github.com/mini4141/rails-sales-intel/actions/workflows/ci.yml/badge.svg)](https://github.com/mini4141/rails-sales-intel/actions/workflows/ci.yml)

A B2B sales-intelligence app. Upload a CSV of contacts; a Rails API stores them in MongoDB, Sidekiq on Redis enriches each one through a Python scoring service, Elasticsearch indexes them, and a React page searches and filters the result. 500 contacts are imported, scored and searchable in about 8 seconds on a laptop.

```mermaid
flowchart LR
  W[React search page<br/>nginx] -->|/api| API[Rails 7.1 API<br/>Mongoid, Rack::Attack]
  API --> MG[(MongoDB)]
  API --> RD[(Redis<br/>ElastiCache on AWS)]
  API -->|CSV| S3[(volume<br/>S3 on AWS)]
  RD --> SK[Sidekiq workers]
  SK -->|POST /score| PY[Python scoring<br/>FastAPI]
  SK --> MG
  SK --> ES[(Elasticsearch 8)]
  API --> ES
  PR[Prometheus] -->|scrape| API & SK & PY
  PR --> GF[Grafana]
```

| Part | Path | Stack |
|---|---|---|
| API and jobs | `api/` | Ruby 3.3, Rails 7.1 API, Mongoid 9, Sidekiq 7, Rack::Attack, elasticsearch-ruby, Prometheus client, lograge JSON logs |
| Scoring | `scoring/` | Python 3.12, FastAPI, prometheus-client |
| Search page | `web/` | React 18, TypeScript, Vite, nginx |
| Kubernetes | `charts/sales-intel` | Helm chart (kind locally, EKS in the cloud) |
| Observability | `observability/` | Prometheus, Grafana dashboard |
| Cloud | `infra/` | Terraform: VPC, EKS, ECR, ElastiCache Redis, S3, IRSA; DocumentDB behind a flag (denied by the test account's SCP, MongoDB ran on EKS) |
| CI | `.github/workflows/ci.yml` | RSpec, pytest, TypeScript build, lint, Compose e2e with Playwright and k6 |

## API

| Method | Path | |
|---|---|---|
| `POST` | `/imports` | CSV upload (`file` field or `text/csv` body), enqueues one job per row |
| `GET` | `/imports/{id}` | rows, enriched, status |
| `GET` | `/contacts?q=&min_score=&size=` | Elasticsearch search, cached in Redis for 10 s (`X-Cache: hit`) |
| `GET` | `/contacts/{id}` | one contact |
| `GET` | `/stats`, `/healthz`, `/metrics` | counters, dependency health, Prometheus |
| | `/sidekiq` | Sidekiq dashboard |

The scoring service has `POST /score`.

## Quickstart (Docker only)

```bash
scripts/dev-up.sh        # build, start, import 500 demo contacts
open http://localhost:18088            # search page (Sidekiq at /sidekiq)
open http://localhost:13030            # Grafana
scripts/test-all.sh      # RSpec, pytest, TypeScript, helm lint, terraform validate, Playwright, k6
scripts/kind.sh          # install the Helm chart on kind once, import, search, delete the cluster
scripts/dev-down.sh
```

## Cloud (AWS, ap-southeast-2)

```bash
scripts/deploy.sh                      # terraform apply, images to ECR, Prometheus, Grafana, app chart, public LB
scripts/capture-proof.sh phase2-cloud  # import 500 contacts on EKS, search, k6, screenshots
scripts/destroy.sh && scripts/verify-destroyed.sh
```

Uses the AWS CLI profile `deployer`. Nothing in the cloud is meant to stay up: the showcase runs for about an hour and is destroyed.

## Proof and write-up

- [proof/README.md](proof/README.md): every captured artifact and what it shows
- [docs/PORTFOLIO.md](docs/PORTFOLIO.md): problem, architecture, decisions, cost
- [docs/DECISIONS.md](docs/DECISIONS.md), [PROGRESS.md](PROGRESS.md)
