#!/bin/bash
# Git Secrets Audit — Scan git history for leaked secrets
# Usage: bash audit.sh [repo-path] [--fail-on-found]

set -euo pipefail

REPO_PATH="${1:-.}"
FAIL_ON_FOUND=false
[[ "${2:-}" == "--fail-on-found" ]] && FAIL_ON_FOUND=true

# Secret patterns (regex)
declare -A PATTERNS=(
    ["AWS Access Key"]='AKIA[0-9A-Z]{16}'
    ["AWS Secret Key"]='(?i)aws_secret_access_key\s*=\s*\S+'
    ["Stripe Live Key"]='sk_live_[0-9a-zA-Z]{24,}'
    ["Stripe Test Key"]='sk_test_[0-9a-zA-Z]{24,}'
    ["GitHub Token"]='ghp_[0-9a-zA-Z]{36}'
    ["GitHub OAuth"]='gho_[0-9a-zA-Z]{36}'
    ["Google API Key"]='AIza[0-9A-Za-z\-_]{35}'
    ["Slack Token"]='xox[bpors]-[0-9a-zA-Z\-]{10,}'
    ["SendGrid Key"]='SG\.[0-9A-Za-z\-_]{22}\.[0-9A-Za-z\-_]{43}'
    ["Private Key"]='-----BEGIN (RSA |EC |DSA )?PRIVATE KEY-----'
    ["Database URL"]='(postgres|mysql|mongodb)://[^:]+:[^@]+@'
    ["JWT Secret"]='(?i)jwt_secret\s*=\s*\S+'
    ["Generic Password"]='(?i)(password|passwd|pwd)\s*=\s*["\x27][^\s"'\'']{8,}'
    ["Generic API Key"]='(?i)api[_-]?key\s*=\s*["\x27][0-9a-zA-Z]{20,}'
)

cd "$REPO_PATH"

echo "=== Git Secrets Audit ==="
echo "Scanning: $(pwd)"

BRANCH_COUNT=$(git branch -a 2>/dev/null | wc -l | tr -d ' ')
COMMIT_COUNT=$(git rev-list --all --count 2>/dev/null || echo 0)
echo "Branches: $BRANCH_COUNT | Commits: $COMMIT_COUNT"
echo ""

FOUND=0

# Check for .env files in history
ENV_COMMITS=$(git log --all --full-history --diff-filter=A -- '*.env' '.env*' --format="%H %ai %ae" 2>/dev/null || true)
if [[ -n "$ENV_COMMITS" ]]; then
    echo "[WARNING] .env files found in git history:"
    while IFS= read -r line; do
        HASH=$(echo "$line" | cut -d' ' -f1)
        DATE=$(echo "$line" | cut -d' ' -f2)
        AUTHOR=$(echo "$line" | cut -d' ' -f4)
        FILES=$(git diff-tree --no-commit-id --name-only -r "$HASH" -- '*.env' '.env*' 2>/dev/null | head -5)
        echo "  Commit: ${HASH:0:7} ($DATE) by $AUTHOR"
        echo "  Files: $FILES"
        echo ""
        ((FOUND++))
    done <<< "$ENV_COMMITS"
fi

# Scan for secret patterns in all commits
for PATTERN_NAME in "${!PATTERNS[@]}"; do
    REGEX="${PATTERNS[$PATTERN_NAME]}"
    MATCHES=$(git log --all -p --format="COMMIT:%H:%ai:%ae" 2>/dev/null | grep -P "$REGEX" 2>/dev/null | head -5 || true)
    if [[ -n "$MATCHES" ]]; then
        SEVERITY="HIGH"
        [[ "$PATTERN_NAME" =~ "AWS"|"Stripe Live"|"Private Key" ]] && SEVERITY="CRITICAL"
        echo "[$SEVERITY] $PATTERN_NAME found in history"
        echo "  Pattern: $REGEX"
        MATCH_COUNT=$(echo "$MATCHES" | wc -l | tr -d ' ')
        echo "  Occurrences: $MATCH_COUNT"
        echo ""
        ((FOUND += MATCH_COUNT))
    fi
done

echo "================================"
echo "Total findings: $FOUND"
echo "================================"

if [[ "$FAIL_ON_FOUND" == true && $FOUND -gt 0 ]]; then
    echo "FAILED: Secrets found in git history"
    exit 1
fi

exit 0
