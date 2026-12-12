# Rails Sales Intel: import, enrich and search 500 contacts in seconds

## Problem

Sales teams search large sets of people and companies, and every new contact has to be enriched before it is useful: scored, sized, made searchable. Doing that inline in the upload request does not scale. The work belongs in background jobs, the results in a document store, and the search in a search engine, with a page on top that shows results while the queue is still draining.

This project builds that path end to end and proves one behaviour on a laptop and on AWS: **a CSV of 500 contacts is stored, enriched by a separate scoring service, indexed and searchable within seconds** (8 s with Docker Compose, 17 s on kind, 10 s on EKS).

## Architecture

```mermaid
flowchart LR
  U[Browser] --> W[React + TypeScript page<br/>nginx]
  W -->|/api| API[Rails 7.1 API<br/>Mongoid, Rack::Attack]
  API -->|CSV| S3[(S3 via IRSA<br/>volume locally)]
  API -->|enqueue| RD[(Redis<br/>ElastiCache)]
  RD --> SK[Sidekiq workers]
  SK -->|POST /score| PY[Python FastAPI<br/>scoring]
  SK --> MG[(MongoDB)]
  SK -->|index| ES[(Elasticsearch 8.19)]
  API -->|search| ES
  API -->|cache 10 s| RD
  PR[Prometheus] -.scrape.-> API & SK & PY
  PR --> GF[Grafana]
```

1. `POST /imports` stores the CSV (S3 in the cloud) and enqueues an `ImportJob`.
2. `ImportJob` inserts one MongoDB document per row in batches and enqueues one `EnrichContactJob` per row with `perform_bulk`.
3. `EnrichContactJob` calls the Python service (`POST /score`), saves score and company size, indexes the contact in Elasticsearch and increments the import's counter atomically (`find_one_and_update` with `$inc`); the last job marks the import `done`.
4. `GET /contacts?q=&min_score=` runs a `multi_match` with a score range filter; identical searches are served from Redis for 10 s (`X-Cache: hit`). Rack::Attack throttles per client IP.
5. The API, Sidekiq and the scoring service export Prometheus metrics; a provisioned Grafana dashboard shows queue size, jobs per second per worker class, job latency p95, API traffic and scoring calls. All services log JSON to stdout.

## Stack and the requirement each part covers

| Requirement | How it is met | Proof |
|---|---|---|
| Ruby on Rails API, REST | Rails 7.1 API (Ruby 3.3): imports, contacts, stats, health, metrics | [rspec.txt](../proof/phase1-local/logs/rspec.txt) |
| MongoDB | Mongoid 9 models, bulk inserts, atomic counters, aggregation | [mongo-count.txt](../proof/phase1-local/logs/mongo-count.txt) |
| Redis and background jobs | Sidekiq 7 with two queues; Redis also holds the search cache and Rack::Attack counters | [02-sidekiq.png](../proof/phase1-local/screenshots/02-sidekiq.png) |
| Elasticsearch | official 8.19 image, explicit mapping, match + filter + aggregation | [es-query.txt](../proof/phase1-local/logs/es-query.txt) |
| React and TypeScript | Vite build served by nginx, search, score filter, CSV upload, live counters | [01-search.png](../proof/phase1-local/screenshots/01-search.png) |
| Python service | FastAPI scoring service with pytest | [pytest.txt](../proof/phase1-local/logs/pytest.txt) |
| Docker, Kubernetes, Helm | Compose locally, one Helm chart for kind and EKS | [kind-helm.txt](../proof/phase1-local/logs/kind-helm.txt), [helm-lint.txt](../proof/phase1-local/logs/helm-lint.txt) |
| Terraform and cloud (GCP mapped to AWS) | VPC, EKS, ECR, ElastiCache, S3, IRSA (DocumentDB code included, see below) | [resources.txt](../proof/phase2-cloud/resources.txt) |
| Performance and caching | Redis search cache, k6 at 10 req/s for 30 s | [k6.txt](../proof/phase1-local/logs/k6.txt) |
| Monitoring | Prometheus and Grafana, JSON logs | [03-grafana.png](../proof/phase1-local/screenshots/03-grafana.png) |
| CI/CD | GitHub Actions: RSpec with real services, pytest, TypeScript, lint, Compose e2e with Playwright and k6 | [04-ci.png](../proof/phase1-local/screenshots/04-ci.png) |

## Results

| | Local (Compose) | kind | AWS (EKS) |
|---|---|---|---|
| 500-row import to all enriched and indexed | 8 s | 17 s | 10 s |
| Search for one company, score >= 60 | 13 hits | 13 hits | 13 hits |
| k6, 10 searches/s for 30 s | 0 failed, p95 27 ms, 93% cache hits | | 0 failed, p95 254 ms (over the internet), 93% cache hits |
| Playwright search-page test | passed | | passed |

![Search page](../proof/phase1-local/screenshots/01-search.png)

![Grafana during the import](../proof/phase1-local/screenshots/03-grafana.png)

On AWS the page runs behind a public load balancer, Sidekiq uses ElastiCache, and the uploaded CSV goes to S3 through IRSA: the pods have no AWS keys, only the web identity token ([cloud-import.txt](../proof/phase2-cloud/logs/cloud-import.txt)).

![Search on AWS](../proof/phase2-cloud/screenshots/cloud-01-search.png)

![Grafana on EKS](../proof/phase2-cloud/screenshots/cloud-03-grafana.png)

## What was hard

- **DocumentDB was not allowed.** The AWS account's organization has a service control policy that explicitly denies `rds:CreateDBCluster`, which DocumentDB uses. The Terraform for DocumentDB (private subnets group, VPC-only security group, TLS CA bundle in the image, `retryWrites=false`) stays in `infra/` behind `enable_documentdb`, and the cloud run used MongoDB 7.0 as a pod on EKS with the same driver and code. The chart switches between the two with one value.
- **Rails 7.1 against the newest gems.** `connection_pool` 3 and `json` 3 removed APIs that Rails 7.1's Redis cache store and JSON encoder still call; both are pinned to 2.x with a comment.
- **Metrics from two processes.** Puma and Sidekiq each keep their own Prometheus registry, so Sidekiq serves its own on `:9394` and the API computes queue gauges from Redis at scrape time. A label named `job` was silently replaced by Prometheus's target label; it is now `worker`.
- **Small things that cost time:** a 5 s scrape interval needs an explicit scrape timeout in Prometheus 3; `kind load` fails on multi-arch images from Docker Desktop's store, so only the project's own images are loaded; the account's Free Tier plan only allows eligible instance types (node `m7i-flex.large`).

## Cost

The AWS stack lived 43 minutes (20:30 to 21:13 UTC): EKS control plane, one `m7i-flex.large` node, `cache.t4g.micro` ElastiCache, a classic load balancer, ECR and S3. Approximate cost: **0.20 to 0.30 USD**. No NAT gateway; `scripts/verify-destroyed.sh` confirmed nothing billable was left ([verify-destroyed.txt](../proof/phase3-destroy/verify-destroyed.txt)).

## Reproduce

```bash
scripts/dev-up.sh                      # Docker only: build, start, import 500 contacts
scripts/test-all.sh                    # RSpec, pytest, TypeScript, helm lint, terraform validate, Playwright, k6
scripts/kind.sh                        # Helm chart on kind once
scripts/capture-proof.sh phase1-local
scripts/deploy.sh                      # AWS profile "deployer", ap-southeast-2
scripts/capture-proof.sh phase2-cloud
scripts/destroy.sh && scripts/verify-destroyed.sh
```
