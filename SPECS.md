# SPECS.md: Rails Sales Intel

## 1. Summary

A B2B sales intelligence tool. Users import contacts, the system enriches them with a score and a company profile, and a React page searches and filters the results. Rails serves the API and runs Sidekiq jobs; MongoDB stores contacts; Elasticsearch powers search; a small Python service computes the score.

**Demo story:**
1. Start the stack and open the search page.
2. Upload a CSV of 500 contacts.
3. Watch Sidekiq process the jobs and the queue drain.
4. Search by company and filter by score.
5. Show the Prometheus job metrics.
6. Repeat the import on EKS.

## 2. Requirement coverage matrix

Each row is a requirement found in the mapped jobs, in generic words (no company names). `Covered by` points to code or config. `Proof` points to a file in `proof/`.

| Requirement | Covered by | Proof |
|---|---|---|
| Ruby on Rails API | `api/` | `logs/rspec.txt` |
| MongoDB data store | Mongoid models | `logs/mongo-count.txt` |
| Redis and background jobs (Sidekiq) | `api/app/jobs` | `screenshots/02-sidekiq.png` |
| Elasticsearch search | `api/app/search` | `logs/es-query.txt` |
| React and TypeScript front end | `web/` | `screenshots/01-search.png` |
| Python service | `scoring/` | `logs/pytest.txt` |
| REST APIs | `api/` routes | `logs/rspec.txt` |
| Docker and Kubernetes, Helm | `charts/` | `logs/helm-lint.txt` |
| Terraform and cloud (GCP mapped to AWS) | `infra/` | `phase2-cloud/resources.txt` |
| Performance and caching | Redis cache, k6 check | `logs/k6.txt` |
| Monitoring | `observability/` | `screenshots/03-grafana.png` |
| CI/CD | `.github/workflows` | `screenshots/04-ci.png` |

Mapped jobs (internal, kept out of the repo): 22, 37. Headline items: Ruby on Rails, MongoDB, Redis, Elasticsearch, React, Python, Kubernetes.

## 3. Architecture

```mermaid
flowchart LR
  W[React search page] --> API[Rails API]
  API --> MG[(MongoDB)]
  API --> RD[(Redis)]
  API --> SK[Sidekiq workers]
  SK --> PY[Python scoring]
  SK --> MG
  SK --> ES[(Elasticsearch)]
  API --> ES
  API --> PR[Prometheus]
  PR --> GF[Grafana]
```

## 4. Repository layout

```
api/            Rails app (Mongoid, Sidekiq)
scoring/        Python FastAPI service
web/            React and Vite
charts/         Helm
observability/  Prometheus and Grafana
infra/          Terraform
scripts/  docs/  tests/  proof/
```

## 5. Features (end-to-end)

### F1: Contact import
- `POST /imports` accepts a CSV (S3 in the cloud, a volume locally) and enqueues one job per row.
- **Accept:** 500 rows produce 500 contacts.

### F2: Enrichment
- A Sidekiq job calls the Python service for a score and a company size, then updates the contact.
- **Accept:** every contact has a score after the queue drains.

### F3: Search
- Contacts are indexed in Elasticsearch; `GET /contacts?q=&min_score=` searches and filters.
- **Accept:** a company name search returns the matching contacts.

### F4: Search page
- React page with a search box, score filter and result table.
- **Accept:** the page lists results for a query.

### F5: Metrics
- Job counts and latency exported to Prometheus.
- **Accept:** Grafana shows the queue drain after an import.

## 6. Data model

- `contact` documents: `name`, `email`, `company`, `title`, `score`, `enriched_at`
- `import` documents: `file`, `rows`, `status`

## 7. Interfaces

- **REST:** `POST /imports`, `GET /contacts`, `GET /contacts/{id}`, `/healthz`
- **Scoring:** `POST /score`

## 8. Test plan

| Layer | Test |
|---|---|
| Unit | RSpec for models and jobs; pytest for scoring |
| Request | RSpec request specs for imports and search |
| E2E | Playwright: search page |
| Load | k6 reads for 30 seconds |
| Chart | `helm lint` |

## 9. Phase 1: Local

Docker Compose runs Rails, Sidekiq, MongoDB, Redis, Elasticsearch, the scoring service, the React app, Prometheus and Grafana. kind runs the Helm chart once.

- [ ] `tests/`: RSpec, pytest, Playwright, k6
- [ ] `logs/`: Mongo count, ES query, queue drain
- [ ] `screenshots/01-search.png`, `02-sidekiq.png`, `03-grafana.png`, `04-ci.png`

## 10. Phase 2: Cloud (AWS)

| Local | AWS |
|---|---|
| MongoDB | DocumentDB (MongoDB compatible) |
| Redis | ElastiCache Redis |
| Elasticsearch pod | Elasticsearch pod on EKS |
| MinIO | S3 |
| kind | EKS |
| local registry | ECR |

`scripts/deploy.sh`:
1. `terraform apply` creates VPC, EKS, ECR, DocumentDB, ElastiCache and S3.
2. Push images and `helm upgrade --install`.
3. Seed and upload the CSV.
4. Run the import, search and k6 check against the public endpoint.

- [ ] `screenshots/01-cloud-search.png`, `02-cloud-grafana.png`
- [ ] `logs/cloud-import.txt`, `resources.txt`

## 11. Phase 3: Destroy

`destroy.sh` deletes Helm releases and LoadBalancers, empties S3 and ECR and runs `terraform destroy`. `verify-destroyed.sh` checks for no EKS, DocumentDB, ElastiCache, load balancers or volumes.

## 12. Out of scope

No real data providers, no sequences or email sending, no multi-tenant billing.
