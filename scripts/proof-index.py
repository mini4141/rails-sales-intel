"""Writes proof/README.md: every artifact on one line with what it proves. Missing files are marked."""
import pathlib

ROOT = pathlib.Path(__file__).resolve().parent.parent / "proof"
ITEMS = {
    "phase1-local": [
        ("screenshots/01-search.png", "React page: search for Northwind with min score 60, results from Elasticsearch"),
        ("screenshots/02-sidekiq.png", "Sidekiq dashboard after the 500-row import (processed jobs, queues drained)"),
        ("screenshots/03-grafana.png", "Grafana: queue size draining, jobs per second, job latency p95, API and scoring traffic"),
        ("screenshots/04-ci.png", "GitHub Actions run on main: RSpec, pytest, TypeScript, lint, Compose e2e all green"),
        ("logs/queue-drain.txt", "500-row CSV import followed second by second until every contact is enriched"),
        ("logs/mongo-count.txt", "MongoDB: 500 contacts, all scored, aggregation per company, one enriched document"),
        ("logs/es-query.txt", "Elasticsearch: match on company, filter on score, company_size aggregation, index count"),
        ("logs/api-search.txt", "REST search through nginx: second identical request served from the Redis cache"),
        ("logs/prometheus-jobs.txt", "Prometheus: Sidekiq job counts by status, p95 job duration, scoring calls"),
        ("logs/kind-helm.txt", "Helm chart installed on kind (MongoDB and Redis in cluster), 500-row import, search"),
        ("logs/rspec.txt", "RSpec request and job specs (imports, search, filter, cache, rate limit, health, metrics)"),
        ("logs/pytest.txt", "pytest for the scoring service"),
        ("logs/helm-lint.txt", "helm lint for the kind and the EKS value sets"),
        ("logs/terraform-validate.txt", "terraform fmt and validate"),
        ("logs/k6.txt", "k6: 10 searches per second for 30 s, thresholds and cache hit rate"),
        ("tests/rspec-junit.xml", "RSpec JUnit report"),
        ("tests/pytest-junit.xml", "pytest JUnit report"),
        ("tests/playwright.txt", "Playwright search-page test output"),
        ("tests/playwright-junit.xml", "Playwright JUnit report"),
        ("tests/k6-summary.json", "k6 summary export"),
    ],
    "phase2-cloud": [
        ("screenshots/cloud-01-search.png", "React page on the public AWS load balancer, results from Elasticsearch on EKS"),
        ("screenshots/cloud-02-sidekiq.png", "Sidekiq dashboard on EKS (Redis is ElastiCache) after the import"),
        ("screenshots/cloud-03-grafana.png", "Grafana on EKS: the import's queue drain and job rates"),
        ("logs/cloud-import.txt", "500-row import on EKS: CSV in S3 through IRSA, contacts in DocumentDB, enriched, searchable"),
        ("logs/cloud-queue-drain.txt", "Queue drain of the cloud import, second by second"),
        ("logs/cloud-mongo-count.txt", "Amazon DocumentDB: 500 contacts, all scored, aggregation per company"),
        ("logs/cloud-es-query.txt", "Elasticsearch on EKS: query, filter, aggregation"),
        ("logs/cloud-api-search.txt", "REST search on the public endpoint, second answer from ElastiCache"),
        ("logs/cloud-prometheus-jobs.txt", "Prometheus on EKS: Sidekiq job metrics"),
        ("tests/k6.txt", "k6 against the public endpoint"),
        ("tests/playwright.txt", "Playwright search-page test against the public endpoint"),
        ("resources.txt", "Terraform state and describe calls: VPC, EKS, ECR, DocumentDB, ElastiCache, S3, IRSA, CLB"),
    ],
    "phase3-destroy": [
        ("verify-destroyed.txt", "After destroy: no EKS, EC2, EBS, load balancer, DocumentDB, ElastiCache, ECR, S3 or VPC left"),
        ("destroy.txt", "Output of scripts/destroy.sh"),
    ],
}
lines = ["# Proof index", "", "Every artifact was captured by a script (`scripts/capture-proof.sh`, `scripts/test-all.sh`, `scripts/kind.sh`, "
         "`scripts/cloud-resources.sh`, `scripts/verify-destroyed.sh`). Account IDs, the deployer IP and passwords are redacted.", ""]
for phase, items in ITEMS.items():
    lines += [f"## {phase}", ""]
    for path, what in items:
        mark = "" if (ROOT / phase / path).exists() else " (missing)"
        lines.append(f"- [`{path}`]({phase}/{path}): {what}{mark}")
    lines.append("")
(ROOT / "README.md").write_text("\n".join(lines))
print("\n".join(l for l in lines if "missing" in l) or "all artifacts present")
