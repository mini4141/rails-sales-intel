"""Contact scoring: a transparent rule set, no external data providers."""
import hashlib
import re

SENIORITY = [
    (("chief", "cto", "ceo", "cfo", "coo", "founder"), 45),
    (("vp", "vice president", "head of"), 38),
    (("director",), 30),
    (("manager", "lead", "principal"), 20),
]
BUYING_ROLES = ("sales", "revenue", "operations", "procurement", "it", "engineering", "data")
FREE_MAIL = ("gmail.", "yahoo.", "hotmail.", "outlook.")
SIZES = ["1-10", "11-50", "51-200", "201-1000", "1001-5000", "5000+"]


def company_size(company: str) -> str:
    """Stand-in for a firmographic lookup: stable per company name."""
    digest = hashlib.sha256(company.strip().lower().encode()).digest()
    return SIZES[digest[0] % len(SIZES)]


def score(name: str, email: str, company: str, title: str) -> dict:
    t = (title or "").lower()
    words = set(re.split(r"[^a-z]+", t))

    def has(term: str) -> bool:  # whole words; phrases as substrings ("cto" must not match "director")
        return term in t if " " in term else term in words

    points = 10
    points += next((p for terms, p in SENIORITY if any(has(w) for w in terms)), 5)
    points += 15 if any(has(r) for r in BUYING_ROLES) else 0
    points += 0 if any(f in (email or "").lower() for f in FREE_MAIL) else 10
    size = company_size(company or "")
    points += SIZES.index(size) * 4
    return {"score": max(0, min(100, points)), "company_size": size}
