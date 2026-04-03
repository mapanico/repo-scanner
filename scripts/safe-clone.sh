#!/bin/bash
# Safe clone wrapper - warns before cloning untrusted repos
# Source this in your shell after running install.sh

# Config file location (set by install.sh)
REPO_SCANNER_CONFIG="${REPO_SCANNER_CONFIG:-$HOME/.config/repo-scanner/config}"

if [[ -f "$REPO_SCANNER_CONFIG" ]]; then
    source "$REPO_SCANNER_CONFIG"
else
    echo "Warning: repo-scanner not configured. Run install.sh first."
    return 1 2>/dev/null || exit 1
fi

# Save original git
if ! type __original_git &>/dev/null; then
    eval "__original_git() { command git \"\$@\"; }"
fi

git() {
    # Check if this is a clone command
    if [[ "$1" == "clone" ]]; then
        # Check if we're in the untrusted repos directory
        if [[ "$PWD" == "$UNTRUSTED_REPOS_DIR"* ]]; then
            local repo_url=""
            # Find the URL argument (skip flags)
            for arg in "${@:2}"; do
                if [[ "$arg" != -* && "$arg" =~ (github\.com|gitlab\.com|bitbucket\.org) ]]; then
                    repo_url="$arg"
                    break
                fi
            done

            echo ""
            echo "WARNING: Cloning in untrusted repo directory!"
            echo "----------------------------------------------"
            echo "Directory: $PWD"
            if [[ -n "$repo_url" ]]; then
                echo "Repository: $repo_url"
            fi
            echo ""
            echo "Options:"
            echo "  [s] Scan first - Run /scan-repo in Claude Code (recommended)"
            echo "  [c] Clone anyway - Proceed without full scanning"
            echo "  [a] Abort - Cancel the clone"
            echo ""
            read -p "Choice [s/c/a]: " choice

            case "$choice" in
                s|S)
                    echo ""
                    echo "To scan this repo, run in Claude Code:"
                    echo ""
                    echo "  /scan-repo $repo_url"
                    echo ""
                    echo "Clone aborted. Use the command above to safely scan and clone."
                    return 1
                    ;;
                c|C)
                    echo ""
                    echo "Proceeding with clone..."
                    echo "Run pattern scan after: $REPO_SCANNER_DIR/scripts/pattern-scan.sh <repo-folder>"
                    echo ""
                    __original_git "$@"
                    local exit_code=$?
                    if [[ $exit_code -eq 0 ]]; then
                        echo ""
                        echo "Clone complete. Consider running pattern scan on the cloned repo."
                    fi
                    return $exit_code
                    ;;
                *)
                    echo "Clone aborted."
                    return 1
                    ;;
            esac
        fi
    fi

    # Not a clone or not in untrusted repos dir - run normally
    __original_git "$@"
}

echo "Safe clone wrapper loaded for: $UNTRUSTED_REPOS_DIR"
echo "  'git clone' will prompt for scanning in this directory."
