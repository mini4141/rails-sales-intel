#!/usr/bin/env bash
# Every local test layer. Needs the local stack (scripts/dev-up.sh). Exits non-zero on any failure.
#   RSpec, pytest, TypeScript build, helm lint, terraform validate, Playwright, k6
source "$(dirname "${BASH_SOURCE[0]}")/lib.sh"
OUT="${TEST_OUT:-$ROOT/proof/phase1-local/tests}"
mkdir -p "$OUT"
fail=0
run() { # name, command...   output to $OUT/<name>.txt
  local name="$1"; shift
  log "== $name"
  if "$@" > "$OUT/$name.txt" 2>&1; then log "   ok"; else log "   FAILED (see $OUT/$name.txt)"; tail -20 "$OUT/$name.txt"; fail=1; fi
}
rspec() {
  docker compose run --rm --no-deps -e RAILS_ENV=test -e REDIS_URL=redis://redis:6379/1 -e SECRET_KEY_BASE=test \
    -v "$(winpath "$OUT"):/out" api bundle exec rspec --format documentation \
    --format RspecJunitFormatter --out /out/rspec-junit.xml
}
pytest_layer() {
  docker build -q --label "$LABEL" --build-arg DEV=1 -t rsi-scoring:dev scoring >/dev/null
  docker run --rm --label "$LABEL" -v "$(winpath "$OUT"):/out" rsi-scoring:dev python -m pytest -v --junitxml=/out/pytest-junit.xml
}
web_build() { # the image build runs tsc -b and vite build; --no-cache so the log shows them every time
  docker compose build --no-cache --progress plain web > "$OUT/.web-build.log" 2>&1 || { tail -30 "$OUT/.web-build.log"; return 1; }
  grep -E 'tsc -b|vite v|modules transformed|built in|dist/' "$OUT/.web-build.log"; rm -f "$OUT/.web-build.log"
}
helm_lint() {
  helm lint charts/sales-intel
  helm lint charts/sales-intel --set mongodb.internal=false --set mongodb.uri=mongodb://x --set redis.internal=false \
    --set redis.url=redis://y --set importBucket=b --set image.registry=r --set web.serviceType=LoadBalancer
}
tf_validate() {
  terraform fmt -check -recursive infra
  terraform -chdir=infra init -backend=false -input=false >/dev/null
  terraform -chdir=infra validate
}

run rspec rspec
run pytest pytest_layer
run web-build web_build
run helm-lint helm_lint
run terraform-validate tf_validate
run playwright bash scripts/e2e.sh "$LOCAL_URL" "$OUT"
run k6 bash scripts/k6.sh "$LOCAL_URL" "$OUT/k6-summary.json"
[ "$fail" = 0 ] && log "all layers green" || log "some layers failed"
exit "$fail"
