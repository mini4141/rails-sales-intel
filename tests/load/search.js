// k6: 10 searches per second for 30 seconds against the public page's /api.
import http from "k6/http";
import { check } from "k6";
import { Rate } from "k6/metrics";

const cacheHits = new Rate("cache_hits");
const queries = ["bluepeak", "northwind", "copperline", "glacier logistics", "vp sales", "cto", "lumen fintech"];

export const options = {
  scenarios: { reads: { executor: "constant-arrival-rate", rate: 10, timeUnit: "1s", duration: "30s", preAllocatedVUs: 10 } },
  thresholds: { http_req_failed: ["rate<0.01"], http_req_duration: ["p(95)<800"], checks: ["rate>0.99"] },
};

export default function () {
  const q = queries[Math.floor(Math.random() * queries.length)];
  const res = http.get(`${__ENV.BASE_URL}/api/contacts?q=${encodeURIComponent(q)}&min_score=40`);
  check(res, { "status 200": (r) => r.status === 200, "has results": (r) => r.json("total") > 0 });
  cacheHits.add(res.headers["X-Cache"] === "hit");
}
