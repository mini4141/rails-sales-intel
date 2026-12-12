import json
import logging
import sys
import time

from fastapi import FastAPI, Request, Response
from prometheus_client import CONTENT_TYPE_LATEST, Counter, Histogram, generate_latest
from pydantic import BaseModel

from .scoring import score


class JsonFormatter(logging.Formatter):
    def format(self, record):
        entry = {"time": self.formatTime(record, "%Y-%m-%dT%H:%M:%S"), "level": record.levelname.lower(),
                 "service": "scoring", "msg": record.getMessage()}
        entry.update(getattr(record, "extra", {}))
        return json.dumps(entry)


handler = logging.StreamHandler(sys.stdout)
handler.setFormatter(JsonFormatter())
log = logging.getLogger("scoring")
log.addHandler(handler)
log.setLevel(logging.INFO)

SCORED = Counter("scoring_requests_total", "Contacts scored", ["company_size"])
LATENCY = Histogram("scoring_request_duration_seconds", "Time to score one contact")

app = FastAPI(title="scoring")


class Contact(BaseModel):
    name: str = ""
    email: str = ""
    company: str = ""
    title: str = ""


@app.post("/score")
def post_score(contact: Contact):
    with LATENCY.time():
        result = score(contact.name, contact.email, contact.company, contact.title)
    SCORED.labels(result["company_size"]).inc()
    return result


@app.get("/healthz")
def healthz():
    return {"status": "ok"}


@app.get("/metrics")
def metrics():
    return Response(generate_latest(), media_type=CONTENT_TYPE_LATEST)


@app.middleware("http")
async def access_log(request: Request, call_next):
    start = time.perf_counter()
    response = await call_next(request)
    if request.url.path not in ("/metrics", "/healthz"):
        log.info("request", extra={"extra": {"path": request.url.path, "status": response.status_code,
                                             "ms": round((time.perf_counter() - start) * 1000, 2)}})
    return response
