#!/bin/bash
# GitHub repository statistics and security info fetcher
# Usage: ./github-stats.sh <owner/repo>
# Requires: gh CLI (authenticated)

set -euo pipefail

REPO="${1:-}"

if [ -z "$REPO" ]; then
    echo "Usage: $0 <owner/repo>"
    echo "Example: $0 facebook/react"
    exit 1
fi

if ! command -v gh &> /dev/null; then
    echo "ERROR: GitHub CLI (gh) not installed."
    echo "Install with: brew install gh"
    echo "Then authenticate: gh auth login"
    exit 1
fi

# Check if authenticated
if ! gh auth status &>/dev/null; then
    echo "ERROR: Not authenticated with GitHub CLI"
    echo "Run: gh auth login"
    exit 1
fi

echo "=== GitHub Repository Analysis ==="
echo "Repository: $REPO"
echo "Date: $(date)"
echo ""

# Fetch basic repo info
echo "--- Basic Info ---"
gh repo view "$REPO" --json name,owner,description,createdAt,pushedAt,stargazerCount,forkCount,isArchived,isPrivate,licenseInfo,homepageUrl 2>/dev/null | jq -r '
"Name: \(.owner.login)/\(.name)
Description: \(.description // "None")
Created: \(.createdAt)
Last Push: \(.pushedAt)
Stars: \(.stargazerCount)
Forks: \(.forkCount)
License: \(.licenseInfo.name // "None")
Archived: \(.isArchived)
Homepage: \(.homepageUrl // "None")"
' || echo "Failed to fetch basic info"

echo ""
echo "--- Trust Indicators ---"

# Get contributor count
contributor_count=$(gh api "repos/$REPO/contributors?per_page=1" 2>/dev/null | jq '. | length' || echo "0")
echo "Has Contributors: $([ "$contributor_count" -gt 0 ] && echo "Yes" || echo "Unknown")"

# Check for security policy
security_policy=$(gh api "repos/$REPO/contents/SECURITY.md" 2>/dev/null && echo "Yes" || echo "No")
echo "Security Policy (SECURITY.md): $security_policy"

# Check for code of conduct
coc=$(gh api "repos/$REPO/community/code_of_conduct" 2>/dev/null && echo "Yes" || echo "No")
echo "Code of Conduct: $coc"

echo ""
echo "--- Security Alerts ---"

# Try to get vulnerability alerts (requires appropriate permissions)
echo "Checking for known vulnerabilities..."
vuln_alerts=$(gh api "repos/$REPO/vulnerability-alerts" 2>&1 || true)
if echo "$vuln_alerts" | grep -q "Vulnerability alerts are enabled"; then
    echo "Dependabot Alerts: Enabled (check GitHub Security tab for details)"
elif echo "$vuln_alerts" | grep -q "Not Found"; then
    echo "Dependabot Alerts: Not accessible (may require repo access)"
else
    echo "Dependabot Alerts: Unknown status"
fi

echo ""
echo "--- Recent Issues (last 10 open) ---"
gh issue list -R "$REPO" --state open --limit 10 --json number,title,createdAt 2>/dev/null | jq -r '.[] | "#\(.number): \(.title) (\(.createdAt | split("T")[0]))"' || echo "Could not fetch issues"

echo ""
echo "--- Security-Related Issues ---"
gh issue list -R "$REPO" --search "security OR vulnerability OR CVE OR malware OR malicious" --state all --limit 5 --json number,title,state 2>/dev/null | jq -r '.[] | "#\(.number) [\(.state)]: \(.title)"' || echo "No security-related issues found"

echo ""
echo "--- Recent Releases ---"
gh release list -R "$REPO" --limit 5 2>/dev/null || echo "No releases found"

echo ""
echo "--- Package Ecosystem Presence ---"
# Check if it's an npm package
if gh api "repos/$REPO/contents/package.json" &>/dev/null; then
    pkg_name=$(gh api "repos/$REPO/contents/package.json" 2>/dev/null | jq -r '.content' | base64 -d 2>/dev/null | jq -r '.name // empty' || true)
    if [ -n "$pkg_name" ]; then
        echo "NPM Package: $pkg_name"
        echo "  Check: https://www.npmjs.com/package/$pkg_name"
    fi
fi

# Check if it's a Python package
if gh api "repos/$REPO/contents/setup.py" &>/dev/null || gh api "repos/$REPO/contents/pyproject.toml" &>/dev/null; then
    echo "Python Package: Likely (check PyPI)"
fi

echo ""
echo "=== Analysis Complete ==="
echo ""
echo "Recommendations:"
echo "1. Check the GitHub Security tab: https://github.com/$REPO/security"
echo "2. Review recent commits for suspicious activity"
echo "3. Search for '$REPO malware' or '$REPO security' online"
echo "4. Verify the package on official registries matches this repo"
