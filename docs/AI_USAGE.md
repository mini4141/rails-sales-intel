# AI usage

Claude Code wrote the code, scripts, Terraform and docs from `CLAUDE.md` and `SPECS.md`. Every change was checked by running it: RSpec, pytest, Playwright, k6, `helm lint`, `terraform validate`, the Docker Compose demo, the kind install and the EKS deployment. Failures were read from the logs and fixed in code; the proof in `proof/` is what the scripts captured, not hand-made. Secrets and account IDs are redacted by the capture scripts before anything is saved.
