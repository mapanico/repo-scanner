# repo-scanner

A security toolkit for scanning untrusted GitHub repositories before using them. Integrates with [Claude Code](https://claude.ai/claude-code) for AI-powered threat analysis.

## Features

- **GitHub reputation checks** - Stars, age, security issues, recent activity
- **Web search for known threats** - Searches for malware reports and CVEs
- **Pattern detection** - Webshells, prompt injection, reverse shells, crypto miners
- **Dependency analysis** - Typosquatted packages, malicious install hooks
- **AV integration** - CrowdStrike Falcon or ClamAV
- **Git clone protection** - Warns before cloning in your untrusted repos directory

## Installation

```bash
# Clone the repo
git clone https://github.com/YOUR_USERNAME/repo-scanner.git
cd repo-scanner

# Run the installer
./install.sh
```

The installer will:
1. Ask where you keep untrusted repositories
2. Set up the Claude Code `/scan-repo` skill
3. Optionally add shell integration for git clone warnings

## Requirements

### Required
- [Claude Code](https://claude.ai/claude-code) - AI assistant CLI
- [GitHub CLI](https://cli.github.com/) - For repository analysis
  ```bash
  brew install gh
  gh auth login
  ```

### Optional (Antivirus)
- **CrowdStrike Falcon** - Enterprise AV (auto-detected if installed)
- **ClamAV** - Open source AV
  ```bash
  brew install clamav
  freshclam  # Update virus definitions
  ```

## Usage

### Scan a repo before cloning (recommended)

```bash
cd ~/untrusted-repos  # Your configured directory
claude                # Start Claude Code
```

Then in Claude Code:
```
/scan-repo https://github.com/owner/repo
```

### What the scan does

1. **GitHub Analysis** - Checks repo age, stars, security issues
2. **Web Search** - Searches for known maliciousness reports
3. **Clone** - Shallow clones the repository
4. **Pattern Scan** - Detects malicious code patterns
5. **AV Check** - Verifies CrowdStrike/ClamAV protection
6. **Dependency Analysis** - Reviews package dependencies
7. **Risk Assessment** - Provides verdict and recommendations

### Git clone protection

If you enabled shell integration, running `git clone` in your untrusted repos directory will prompt:

```
WARNING: Cloning in untrusted repo directory!
----------------------------------------------
Directory: /Users/you/untrusted-repos
Repository: https://github.com/sketchy/repo

Options:
  [s] Scan first - Run /scan-repo in Claude Code (recommended)
  [c] Clone anyway - Proceed without full scanning
  [a] Abort - Cancel the clone

Choice [s/c/a]:
```

## What It Detects

| Category | Examples |
|----------|----------|
| **Webshells** | PHP eval injection, c99, r57, b374k |
| **Prompt Injection** | "ignore instructions", jailbreaks, system markers |
| **Reverse Shells** | bash /dev/tcp, netcat -e, python sockets |
| **Crypto Miners** | coinhive, xmrig, stratum+tcp |
| **Data Exfiltration** | curl/wget with base64, encoded payloads |
| **Obfuscation** | Hex strings, fromCharCode, compiled Python |
| **Supply Chain** | Typosquatted packages (requets, crytpo) |
| **Install Hooks** | Malicious preinstall/postinstall scripts |

## Risk Levels

| Level | Meaning |
|-------|---------|
| **LOW** | Established repo, clean scans, no pattern matches |
| **MEDIUM** | Newer repo, minor flags, warrants review |
| **HIGH** | Pattern matches found, suspicious code detected |
| **CRITICAL** | Malware detected, known malicious, severe issues |

## Manual Script Usage

Run scripts directly without Claude Code:

```bash
# Check AV status
./scripts/crowdstrike-check.sh
./scripts/clamscan.sh /path/to/repo

# Pattern scan
./scripts/pattern-scan.sh /path/to/repo

# GitHub analysis
./scripts/github-stats.sh owner/repo
```

## Configuration

Config is stored in `~/.config/repo-scanner/config`:

```bash
# Directory where you clone untrusted repositories
UNTRUSTED_REPOS_DIR="/path/to/your/untrusted-repos"

# Location of repo-scanner scripts
REPO_SCANNER_DIR="/path/to/repo-scanner"
```

## Contributing

Issues and PRs welcome! Please ensure any contributions:
- Don't introduce security vulnerabilities
- Include tests for new detection patterns
- Update documentation as needed

## License

MIT
