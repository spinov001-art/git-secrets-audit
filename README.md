# Git Secrets Audit

Scan git history for accidentally committed secrets, API keys, and credentials.

**Catches what `.gitignore` missed — secrets already in your git history.**

## The Problem

Adding `.env` to `.gitignore` doesn't remove it from git history. If you ever committed secrets before adding `.gitignore`, they're still accessible to anyone with repo access.

## Features

- Scans entire git history (all branches, all commits)
- Detects 30+ secret patterns (AWS, Stripe, GitHub tokens, DB passwords, etc.)
- Finds `.env` files that were committed then deleted
- Reports exact commit hash and author
- CI/CD ready with exit codes
- No external dependencies (pure bash + git)

## Quick Start

```bash
git clone https://github.com/spinov001-art/git-secrets-audit.git

# Scan current repo
cd your-project
bash /path/to/git-secrets-audit/audit.sh

# Or scan a specific repo
bash audit.sh /path/to/repo
```

## What It Detects

| Pattern | Example |
|---------|---------|
| AWS Access Keys | `AKIA...` |
| AWS Secret Keys | `AWS_SECRET_ACCESS_KEY=...` |
| Stripe Keys | `sk_live_...`, `sk_test_...` |
| GitHub Tokens | `ghp_...`, `gho_...` |
| Google API Keys | `AIza...` |
| Private Keys | `-----BEGIN RSA PRIVATE KEY-----` |
| Database URLs | `postgres://user:pass@...` |
| JWT Secrets | `JWT_SECRET=...` |
| SendGrid | `SG.xxx` |
| Slack Tokens | `xoxb-...`, `xoxp-...` |
| And 20+ more... | |

## Example Output

```
=== Git Secrets Audit ===
Scanning: /path/to/my-project
Branches: 5 | Commits: 342

[CRITICAL] AWS Secret Key found
  Commit: a1b2c3d (2024-01-15)
  Author: developer@company.com
  File: config/.env
  Line: AWS_SECRET_ACCESS_KEY=wJalrXUtnFEMI...

[HIGH] Stripe Live Key found  
  Commit: d4e5f6g (2024-02-20)
  Author: developer@company.com
  File: .env
  Line: STRIPE_SECRET_KEY=sk_live_51H7...

[WARNING] .env file found in history (deleted in later commit)
  First appeared: commit b2c3d4e (2024-01-10)
  Deleted in: commit f7g8h9i (2024-01-12)

Summary: 2 critical, 1 high, 1 warning
```

## CI/CD Integration

```yaml
# .github/workflows/secrets-audit.yml
name: Secrets Audit
on: [push, pull_request]

jobs:
  audit:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4
        with:
          fetch-depth: 0  # Full history
      - run: bash audit.sh . --fail-on-found
```

## Related Tools

- [github-security-scanner](https://github.com/spinov001-art/github-security-scanner) — Scan repos for dependency vulnerabilities
- [env-secrets-checker](https://github.com/spinov001-art/env-secrets-checker) — Scan for committed .env files
- [api-vulnerability-scanner](https://github.com/spinov001-art/api-vulnerability-scanner) — OWASP Top 10 API testing

## Author

**Aleksej Spinov** — Security tools for developers

- Portfolio: [spinov001-art.github.io](https://spinov001-art.github.io)
- Dev.to: [dev.to/0012303](https://dev.to/0012303)

## License

MIT
