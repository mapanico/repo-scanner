#!/bin/bash
# Suspicious pattern scanner for code repositories
# Detects webshells, prompt injection, malicious scripts, etc.
# Usage: ./pattern-scan.sh <directory>

set -euo pipefail

DIR="${1:-.}"
FOUND_ISSUES=0

echo "=== Suspicious Pattern Scan ==="
echo "Target: $DIR"
echo "Date: $(date)"
echo ""

# Colors for output
RED='\033[0;31m'
YELLOW='\033[1;33m'
GREEN='\033[0;32m'
NC='\033[0m' # No Color

scan_pattern() {
    local category="$1"
    local pattern="$2"
    local description="$3"

    results=$(grep -rn --include="*" -E "$pattern" "$DIR" 2>/dev/null | head -20 || true)
    if [ -n "$results" ]; then
        echo -e "${RED}[!] $category: $description${NC}"
        echo "$results" | while read -r line; do
            echo "    $line"
        done
        echo ""
        FOUND_ISSUES=$((FOUND_ISSUES + 1))
    fi
}

echo "--- Scanning for Webshells & Backdoors ---"
scan_pattern "WEBSHELL" "eval\s*\(\s*\\\$_(GET|POST|REQUEST|COOKIE)" "PHP webshell pattern (eval with user input)"
scan_pattern "WEBSHELL" "base64_decode\s*\(\s*\\\$_(GET|POST|REQUEST)" "PHP encoded webshell"
scan_pattern "WEBSHELL" "assert\s*\(\s*\\\$_(GET|POST|REQUEST)" "PHP assert injection"
scan_pattern "WEBSHELL" "system\s*\(\s*\\\$_(GET|POST|REQUEST)" "PHP system command injection"
scan_pattern "WEBSHELL" "passthru|shell_exec|proc_open|popen" "PHP shell execution functions"
scan_pattern "BACKDOOR" "c99|r57|b374k|weevely" "Known webshell signatures"

echo "--- Scanning for Prompt Injection Patterns ---"
scan_pattern "PROMPT_INJECTION" "ignore (previous|all|prior|above) instructions" "Prompt injection - ignore instructions"
scan_pattern "PROMPT_INJECTION" "disregard (previous|all|your) (instructions|rules|guidelines)" "Prompt injection - disregard"
scan_pattern "PROMPT_INJECTION" "you are now|you must now|from now on you" "Prompt injection - role override"
scan_pattern "PROMPT_INJECTION" "SYSTEM:|<\|im_start\|>system|<system>" "Prompt injection - system markers"
scan_pattern "PROMPT_INJECTION" "jailbreak|DAN mode|developer mode override" "Prompt injection - jailbreak terms"

echo "--- Scanning for Suspicious Scripts ---"
scan_pattern "CRYPTO_MINER" "coinhive|cryptonight|stratum\+tcp|xmrig|monero" "Cryptocurrency mining signatures"
scan_pattern "DATA_EXFIL" "curl.*\|.*base64|wget.*-q.*\$\(" "Data exfiltration pattern"
scan_pattern "REVERSE_SHELL" "bash -i.*>/dev/tcp|nc -e|ncat.*-e|python.*socket.*connect" "Reverse shell patterns"
scan_pattern "KEYLOGGER" "onkeypress|onkeydown|addEventListener.*keydown.*fetch" "Keylogger patterns"

echo "--- Scanning for Malicious Package Patterns ---"
scan_pattern "TYPOSQUAT" "requets|reqeusts|urlib|crytpo|coloura" "Common typosquat package names"
scan_pattern "POSTINSTALL" "preinstall.*curl|postinstall.*wget|preinstall.*nc " "Suspicious install hooks"
scan_pattern "OBFUSCATED" "\\\\x[0-9a-f]{2}\\\\x[0-9a-f]{2}\\\\x[0-9a-f]{2}" "Hex-encoded strings"
scan_pattern "OBFUSCATED" "String\.fromCharCode\([0-9,\s]+\)" "JS character code obfuscation"
scan_pattern "OBFUSCATED" "exec\(compile\(|__import__\(__builtins__\)" "Python obfuscated execution"

echo "--- Scanning for Credential Harvesting ---"
scan_pattern "CRED_HARVEST" "password.*=.*input|getpass|stdin.*password" "Password input capture"
scan_pattern "CRED_HARVEST" "AWS_SECRET|GITHUB_TOKEN|api[_-]?key.*=.*['\"][a-zA-Z0-9]" "Hardcoded credentials/tokens"
scan_pattern "PHISHING" "login.*form.*action=.*http" "Potential phishing form"

echo "--- Scanning for Suspicious File Types ---"
suspicious_files=$(find "$DIR" -type f \( -name "*.exe" -o -name "*.dll" -o -name "*.scr" -o -name "*.bat" -o -name "*.cmd" -o -name "*.ps1" -o -name "*.vbs" -o -name "*.hta" \) 2>/dev/null | head -20 || true)
if [ -n "$suspicious_files" ]; then
    echo -e "${YELLOW}[?] SUSPICIOUS FILES: Potentially dangerous file types found${NC}"
    echo "$suspicious_files" | while read -r f; do
        echo "    $f"
    done
    echo ""
    FOUND_ISSUES=$((FOUND_ISSUES + 1))
fi

# Check for hidden files/directories (excluding .git, .github, common dotfiles)
hidden_suspicious=$(find "$DIR" -name ".*" -not -name ".git" -not -name ".github" -not -name ".gitignore" -not -name ".gitattributes" -not -name ".editorconfig" -not -name ".prettierrc*" -not -name ".eslint*" -not -name ".env*" -not -name ".npmrc" -not -name ".nvmrc" -not -name ".python-version" -not -name ".node-version" -not -name ".DS_Store" -not -path "*/.git/*" -type f 2>/dev/null | head -20 || true)
if [ -n "$hidden_suspicious" ]; then
    echo -e "${YELLOW}[?] HIDDEN FILES: Unusual hidden files found (review manually)${NC}"
    echo "$hidden_suspicious" | while read -r f; do
        echo "    $f"
    done
    echo ""
fi

echo "=== Scan Complete ==="
if [ $FOUND_ISSUES -eq 0 ]; then
    echo -e "${GREEN}No obvious malicious patterns detected.${NC}"
    echo "Note: This is a heuristic scan. Manual review is still recommended."
else
    echo -e "${RED}Found $FOUND_ISSUES categories of suspicious patterns!${NC}"
    echo "Please review the flagged items carefully before using this code."
    exit 1
fi
