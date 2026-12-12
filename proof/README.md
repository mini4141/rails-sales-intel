# Proof index

Every artifact was captured by a script (`scripts/capture-proof.sh`, `scripts/test-all.sh`, `scripts/kind.sh`, `scripts/cloud-resources.sh`, `scripts/verify-destroyed.sh`). Account IDs, the deployer IP and passwords are redacted.

## phase1-local

- [`screenshots/01-search.png`](phase1-local/screenshots/01-search.png): React page: search for Northwind with min score 60, results from Elasticsearch
- [`screenshots/02-sidekiq.png`](phase1-local/screenshots/02-sidekiq.png): Sidekiq dashboard after the 500-row import (processed jobs, queues drained)
- [`screenshots/03-grafana.png`](phase1-local/screenshots/03-grafana.png): Grafana: queue size draining, jobs per second, job latency p95, API and scoring traffic
- [`screenshots/04-ci.png`](phase1-local/screenshots/04-ci.png): GitHub Actions run on main: RSpec, pytest, TypeScript, lint, Compose e2e all green
- [`logs/queue-drain.txt`](phase1-local/logs/queue-drain.txt): 500-row CSV import followed second by second until every contact is enriched
- [`logs/mongo-count.txt`](phase1-local/logs/mongo-count.txt): MongoDB: 500 contacts, all scored, aggregation per company, one enriched document
- [`logs/es-query.txt`](phase1-local/logs/es-query.txt): Elasticsearch: match on company, filter on score, company_size aggregation, index count
- [`logs/api-search.txt`](phase1-local/logs/api-search.txt): REST search through nginx: second identical request served from the Redis cache
- [`logs/prometheus-jobs.txt`](phase1-local/logs/prometheus-jobs.txt): Prometheus: Sidekiq job counts by status, p95 job duration, scoring calls
- [`logs/kind-helm.txt`](phase1-local/logs/kind-helm.txt): Helm chart installed on kind (MongoDB and Redis in cluster), 500-row import, search
- [`logs/rspec.txt`](phase1-local/logs/rspec.txt): RSpec request and job specs (imports, search, filter, cache, rate limit, health, metrics)
- [`logs/pytest.txt`](phase1-local/logs/pytest.txt): pytest for the scoring service
- [`logs/helm-lint.txt`](phase1-local/logs/helm-lint.txt): helm lint for the kind and the EKS value sets
- [`logs/terraform-validate.txt`](phase1-local/logs/terraform-validate.txt): terraform fmt and validate
- [`logs/k6.txt`](phase1-local/logs/k6.txt): k6: 10 searches per second for 30 s, thresholds and cache hit rate
- [`tests/rspec-junit.xml`](phase1-local/tests/rspec-junit.xml): RSpec JUnit report
- [`tests/pytest-junit.xml`](phase1-local/tests/pytest-junit.xml): pytest JUnit report
- [`tests/playwright.txt`](phase1-local/tests/playwright.txt): Playwright search-page test output
- [`tests/playwright-junit.xml`](phase1-local/tests/playwright-junit.xml): Playwright JUnit report
- [`tests/k6-summary.json`](phase1-local/tests/k6-summary.json): k6 summary export

## phase2-cloud

- [`screenshots/cloud-01-search.png`](phase2-cloud/screenshots/cloud-01-search.png): React page on the public AWS load balancer, results from Elasticsearch on EKS (missing)
- [`screenshots/cloud-02-sidekiq.png`](phase2-cloud/screenshots/cloud-02-sidekiq.png): Sidekiq dashboard on EKS (Redis is ElastiCache) after the import (missing)
- [`screenshots/cloud-03-grafana.png`](phase2-cloud/screenshots/cloud-03-grafana.png): Grafana on EKS: the import's queue drain and job rates (missing)
- [`logs/cloud-import.txt`](phase2-cloud/logs/cloud-import.txt): 500-row import on EKS: CSV in S3 through IRSA, contacts in DocumentDB, enriched, searchable (missing)
- [`logs/cloud-queue-drain.txt`](phase2-cloud/logs/cloud-queue-drain.txt): Queue drain of the cloud import, second by second (missing)
- [`logs/cloud-mongo-count.txt`](phase2-cloud/logs/cloud-mongo-count.txt): Amazon DocumentDB: 500 contacts, all scored, aggregation per company (missing)
- [`logs/cloud-es-query.txt`](phase2-cloud/logs/cloud-es-query.txt): Elasticsearch on EKS: query, filter, aggregation (missing)
- [`logs/cloud-api-search.txt`](phase2-cloud/logs/cloud-api-search.txt): REST search on the public endpoint, second answer from ElastiCache (missing)
- [`logs/cloud-prometheus-jobs.txt`](phase2-cloud/logs/cloud-prometheus-jobs.txt): Prometheus on EKS: Sidekiq job metrics (missing)
- [`tests/k6.txt`](phase2-cloud/tests/k6.txt): k6 against the public endpoint (missing)
- [`tests/playwright.txt`](phase2-cloud/tests/playwright.txt): Playwright search-page test against the public endpoint (missing)
- [`resources.txt`](phase2-cloud/resources.txt): Terraform state and describe calls: VPC, EKS, ECR, DocumentDB, ElastiCache, S3, IRSA, CLB (missing)

## phase3-destroy

- [`verify-destroyed.txt`](phase3-destroy/verify-destroyed.txt): After destroy: no EKS, EC2, EBS, load balancer, DocumentDB, ElastiCache, ECR, S3 or VPC left (missing)
- [`destroy.txt`](phase3-destroy/destroy.txt): Output of scripts/destroy.sh (missing)
