from fastapi.testclient import TestClient

from app.main import app
from app.scoring import SIZES, company_size, score

client = TestClient(app)


def test_senior_buyer_scores_higher_than_individual_contributor():
    vp = score("Ada Park", "ada@bluepeak.example", "Bluepeak Logistics", "VP Sales")
    ic = score("Ben Ito", "ben@gmail.com", "Bluepeak Logistics", "Intern")
    assert vp["score"] > ic["score"]
    assert 0 <= ic["score"] <= vp["score"] <= 100


def test_company_size_is_stable_per_company():
    assert company_size("Bluepeak Logistics") == company_size("  bluepeak logistics ")
    assert company_size("Northwind Analytics") in SIZES


def test_score_endpoint_and_metrics():
    res = client.post("/score", json={"name": "Cy", "email": "cy@northwind.example", "company": "Northwind", "title": "CTO"})
    assert res.status_code == 200
    assert set(res.json()) == {"score", "company_size"}
    assert client.get("/healthz").json() == {"status": "ok"}
    assert "scoring_requests_total" in client.get("/metrics").text
