# Decisions

One line each: date, decision, reason.

- 2026-12-13: AWS profile is the shared `deployer` (CLAUDE.md names a per-project profile); the operations guide uses one shared profile for all AWS projects.
- 2026-12-13: Ruby, Python, Node, Playwright and k6 all run in containers (official images, Ruby 3.3.14 from `ruby:3.3-slim-bookworm`); no host toolchain installed. Gem, pip and npm caches live in labelled Docker volumes or inside images.
- 2026-12-13: Terraform providers pinned to aws 6.74.0 and random 3.9.1 (already in the plugin cache). No tls provider: IAM ignores the OIDC thumbprint for EKS issuers, so a fixed placeholder thumbprint is used.
