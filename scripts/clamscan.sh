#!/bin/bash
# ClamAV scanner for repository directories
# Usage: ./clamscan.sh <directory>

set -euo pipefail

DIR="${1:-.}"

if ! command -v clamscan &> /dev/null; then
    echo "ERROR: ClamAV not installed. Install with: brew install clamav"
    echo "After install, run: freshclam  (to update virus definitions)"
    exit 1
fi

echo "=== ClamAV Scan Results ==="
echo "Target: $DIR"
echo "Date: $(date)"
echo ""

# Run clamscan with useful options:
# -r: recursive
# -i: only show infected files
# --detect-pua: detect potentially unwanted applications
# --scan-mail: scan mail files
# --scan-archive: scan archives
clamscan -r -i --detect-pua=yes --scan-archive=yes "$DIR" 2>&1

SCAN_EXIT=$?

echo ""
if [ $SCAN_EXIT -eq 0 ]; then
    echo "STATUS: CLEAN - No threats detected"
elif [ $SCAN_EXIT -eq 1 ]; then
    echo "STATUS: INFECTED - Threats found!"
    exit 1
else
    echo "STATUS: ERROR - Scan encountered errors (exit code: $SCAN_EXIT)"
    exit $SCAN_EXIT
fi
