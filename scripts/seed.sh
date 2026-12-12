#!/usr/bin/env bash
# Upload the 500-contact CSV and follow the import until every contact is enriched.
#   scripts/seed.sh [base url]   (default: the local page)
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
BASE="${1:-$LOCAL_URL}"
CSV="${CSV:-tests/data/contacts-500.csv}"
start=$(date +%s)
id="$(curl -sf -F "file=@$CSV" "$BASE/api/imports" | python -c 'import json,sys; print(json.load(sys.stdin)["id"])')"
echo "# $(date -u +%FT%TZ) POST /imports $(basename "$CSV") ($(($(wc -l < "$CSV") - 1)) rows) -> import $id"
echo "# t(s)  status     rows  enriched  queued_jobs"
for _ in $(seq 1 300); do
  imp="$(curl -sf "$BASE/api/imports/$id")"; st="$(curl -sf "$BASE/api/stats")"
  python -c 'import json,sys; i=json.loads(sys.argv[1]); s=json.loads(sys.argv[2]); print("%5d  %-9s %5d  %8d  %11d" % (int(sys.argv[3]), i["status"], i["rows"], i["enriched"], s["enqueued"]))' \
    "$imp" "$st" "$(($(date +%s) - start))"
  echo "$imp" | grep -q '"status":"done"' && break
  sleep 1
done
echo "$imp" | grep -q '"status":"done"' || { echo "import did not finish" >&2; exit 1; }
echo "# import done in $(($(date +%s) - start)) s"
