#!/usr/bin/env bash
# Capture proof from the running system, never by hand. Runs the demo story end to end on a clean data set.
#   scripts/capture-proof.sh phase1-local   needs scripts/dev-up.sh
#   scripts/capture-proof.sh phase2-cloud   needs scripts/deploy.sh
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
PHASE="${1:?phase1-local or phase2-cloud}"
P="$ROOT/proof/$PHASE"
mkdir -p "$P/logs" "$P/screenshots" "$P/tests"
H=http://host.docker.internal
if [ "$PHASE" = phase2-cloud ]; then
  source scripts/cloud-lib.sh
  BASE="$CLOUD_URL"; PAGE="$CLOUD_URL"; PREFIX="cloud-"
  DB="$([ -n "${DOCDB_ENDPOINT:-}" ] && echo "Amazon DocumentDB" || echo "MongoDB 7.0 on EKS (DocumentDB denied by the account SCP)")"
  rails_runner() { kubectl exec deploy/api -c api -- bin/rails runner "$1"; }
  kubectl -n monitoring port-forward --address 0.0.0.0 svc/grafana 13031:80 >/dev/null 2>&1 & PF1=$!
  kubectl -n monitoring port-forward --address 0.0.0.0 svc/prometheus-server 19098:80 >/dev/null 2>&1 & PF2=$!
  trap 'kill $PF1 $PF2 2>/dev/null || true' EXIT
  GRAFANA="$H:13031"; PROM=http://localhost:19098
  wait_for "grafana port-forward" 30 curl -sf http://localhost:13031/api/health
else
  BASE="$LOCAL_URL"; PAGE="$H:18088"; PREFIX=""; DB="MongoDB 7.0"
  rails_runner() { docker compose exec -T api bin/rails runner "$1"; }
  GRAFANA="$H:13030"; PROM=http://localhost:19099
fi

echo "== 0. clean data set (MongoDB, Elasticsearch index, Sidekiq stats, cache)"
rails_runner 'Mongoid.purge!; ContactSearch.reset!; Sidekiq::Stats.new.reset; Rails.cache.clear; puts "reset done"'
sleep 20   # a flat line on the dashboards before the import

echo "== 1. import 500 contacts and follow the queue drain"
bash scripts/seed.sh "$BASE" 2>&1 | redact | tee "$P/logs/${PREFIX}queue-drain.txt"

echo "== 2. what is stored in $DB"
rails_runner '
puts "# #{Time.now.utc.iso8601} '"$DB"', database #{Mongoid.default_client.database.name}"
puts "contacts: #{Contact.count}"
puts "contacts with a score: #{Contact.where(:score.ne => nil).count}"
puts "imports: #{Import.all.map(&:as_json).to_json}"
puts "\n# contacts per company (aggregation, top 5)"
Contact.collection.aggregate([{ "$group" => { _id: "$company", n: { "$sum" => 1 }, avg_score: { "$avg" => "$score" } } }, { "$sort" => { avg_score: -1 } }, { "$limit" => 5 }]).each { |r| puts format("%-24s %3d contacts, average score %.1f", r["_id"], r["n"], r["avg_score"]) }
puts "\n# one enriched document"
puts JSON.pretty_generate(Contact.where(company: "Northwind Analytics").first.attributes.except("_id", "import_id"))
' 2>&1 | redact | tee "$P/logs/${PREFIX}mongo-count.txt"

echo "== 3. Elasticsearch query (match on company, filter on score)"
rails_runner '
body = { query: { bool: { must: [{ match: { company: "Northwind Analytics" } }], filter: [{ range: { score: { gte: 60 } } }] } },
         size: 3, sort: [{ score: "desc" }], aggs: { sizes: { terms: { field: "company_size" } } } }
puts "# #{Time.now.utc.iso8601} POST #{ContactSearch::INDEX}/_search"
puts JSON.pretty_generate(body)
res = ContactSearch.client.search(index: ContactSearch::INDEX, body: body)
puts "\n# response: #{res["hits"]["total"]["value"]} hits in #{res["took"]} ms"
res["hits"]["hits"].each { |h| s = h["_source"]; puts format("%-14s %-28s %-20s score %3d", s["name"], s["title"], s["company"], s["score"]) }
puts "company_size buckets: #{res["aggregations"]["sizes"]["buckets"].map { |b| [b["key"], b["doc_count"]] }.to_h}"
puts "documents in the index: #{ContactSearch.client.count(index: ContactSearch::INDEX)["count"]}"
' 2>&1 | redact | tee "$P/logs/${PREFIX}es-query.txt"

echo "== 4. REST search through the page's /api (twice: the second answer comes from the Redis cache)"
{
  for i in 1 2; do
    echo "# GET /api/contacts?q=northwind&min_score=60&size=2  (request $i)"
    curl -s -D - "$BASE/api/contacts?q=northwind&min_score=60&size=2" | grep -iE '^(HTTP|x-cache|\{)' | python -c "import sys,json
for l in sys.stdin:
    l=l.strip()
    print(json.dumps(json.loads(l), indent=1) if l.startswith('{') else l)"
  done
} 2>&1 | redact | tee "$P/logs/${PREFIX}api-search.txt"

if [ "$PHASE" = phase2-cloud ]; then
  echo "== 4b. the cloud import in one file: CSV in S3 through IRSA, contacts in MongoDB, searchable"
  {
    echo "# $(date -u +%FT%TZ) public endpoint $CLOUD_URL"
    echo; echo "# the API and Sidekiq pods carry no AWS keys: the SDK uses the IRSA web identity token"
    kubectl get sa sales-intel-app -o jsonpath='service account role: {.metadata.annotations.eks\.amazonaws\.com/role-arn}{"\n"}'
    kubectl get pod -l app=api -o jsonpath='{range .items[0].spec.containers[0].env[*]}{.name}{"\n"}{end}' | grep -E '^AWS_(ROLE_ARN|WEB_IDENTITY_TOKEN_FILE)$'
    echo; echo "# uploaded CSV files in S3 (written by the API, read by Sidekiq)"
    aws s3 ls "s3://$IMPORT_BUCKET/imports/"
    echo; cat "$P/logs/${PREFIX}queue-drain.txt"
    echo; echo "# MongoDB driver connected to $DB"
    rails_runner 'c = Mongoid.default_client; puts "hosts: #{c.cluster.servers.map(&:address).map(&:to_s).uniq.join(", ")}"; puts "tls: #{c.options[:ssl] || c.options[:tls]}  retry_writes: #{c.options[:retry_writes]}"; puts "contacts: #{Contact.count}, scored: #{Contact.where(:score.ne => nil).count}"; i = Import.order_by(created_at: :desc).first; puts "last import: #{i.as_json.to_json}"'
    echo; echo "# Redis is ElastiCache"
    rails_runner 'puts Sidekiq.redis { |r| r.call("INFO", "server") }.lines.grep(/redis_version|redis_mode|os:/).join'
    echo; echo "# search on the public endpoint"
    curl -s "$BASE/api/contacts?q=Northwind&min_score=60&size=3" | python -m json.tool
  } 2>&1 | redact | tee "$P/logs/cloud-import.txt"
fi

echo "== 5. k6 (30 s of searches) and the Playwright search test"
bash scripts/k6.sh "$BASE" "$P/tests/k6-summary.json" 2>&1 | redact | tee "$P/tests/k6.txt"
bash scripts/e2e.sh "$PAGE" "$P/tests" 2>&1 | redact | tee "$P/tests/playwright.txt"

echo "== 6. Prometheus job metrics and screenshots"
sleep 10
{
  echo "# $(date -u +%FT%TZ) Prometheus queries"
  for q in 'sum by (worker, status) (sidekiq_jobs_total)' 'max(sidekiq_processed_total)' 'max(contacts_enriched)' \
           'histogram_quantile(0.95, sum by (le, worker) (rate(sidekiq_job_duration_seconds_bucket[5m])))' 'sum(scoring_requests_total)'; do
    echo; echo "> $q"
    curl -s --get "$PROM/api/v1/query" --data-urlencode "query=$q" | python -c "import json,sys
for r in json.load(sys.stdin)['data']['result']: print(' ', r['metric'] or '', r['value'][1])"
  done
} 2>&1 | redact | tee "$P/logs/${PREFIX}prometheus-jobs.txt"
G="$GRAFANA/d/sales-intel/sales-intel?orgId=1&from=now-10m&to=now&kiosk"
bash scripts/playwright.sh "$P/screenshots" "[
  {\"url\":\"$PAGE/?q=Northwind&min_score=60\",\"out\":\"${PREFIX}01-search.png\",\"wait\":3000},
  {\"url\":\"$PAGE/sidekiq\",\"out\":\"${PREFIX}02-sidekiq.png\",\"wait\":3000},
  {\"url\":\"$G\",\"out\":\"${PREFIX}03-grafana.png\",\"wait\":8000}
]"
if [ "$PHASE" = phase1-local ]; then   # the coverage matrix names these logs
  for f in rspec pytest helm-lint k6 terraform-validate; do cp -f "$P/tests/$f.txt" "$P/logs/$f.txt" 2>/dev/null || true; done
fi
echo "proof captured in proof/$PHASE"
