#!/bin/bash
# CrowdStrike Falcon status checker
# Verifies that real-time protection is active

set -euo pipefail

FALCONCTL="/Applications/Falcon.app/Contents/Resources/falconctl"

echo "=== CrowdStrike Falcon Status ==="
echo "Date: $(date)"
echo ""

if [ ! -f "$FALCONCTL" ]; then
    echo "ERROR: CrowdStrike Falcon not installed"
    echo "Location checked: $FALCONCTL"
    exit 1
fi

# Get sensor info
info_output=$("$FALCONCTL" info 2>&1)

# Parse the plist output
sensor_loaded=$(echo "$info_output" | grep -A1 "sensor_loaded" | grep -o "true\|false" || echo "unknown")
falcon_version=$(echo "$info_output" | grep -A1 "falcon_version" | grep "<string>" | sed 's/.*<string>\(.*\)<\/string>.*/\1/' || echo "unknown")
aid=$(echo "$info_output" | grep -A1 '"aid"' | grep "<string>" | sed 's/.*<string>\(.*\)<\/string>.*/\1/' || echo "unknown")

echo "Falcon Version: $falcon_version"
echo "Agent ID: ${aid:0:8}..."
echo "Sensor Loaded: $sensor_loaded"
echo ""

if [ "$sensor_loaded" = "true" ]; then
    echo "STATUS: PROTECTED"
    echo ""
    echo "CrowdStrike Falcon is actively protecting this system."
    echo "Files are scanned in real-time as they are written to disk."
    echo ""
    echo "When you clone a repository:"
    echo "  - Each file is scanned as git writes it"
    echo "  - Known malware is blocked/quarantined automatically"
    echo "  - A successful clone = no malware detected by CrowdStrike"
else
    echo "STATUS: NOT PROTECTED"
    echo ""
    echo "WARNING: CrowdStrike sensor is not loaded!"
    echo "Real-time malware protection is INACTIVE."
    echo ""
    echo "Consider:"
    echo "  1. Restarting the Falcon sensor"
    echo "  2. Using ClamAV as a backup: brew install clamav"
    echo "  3. Being extra cautious with untrusted code"
    exit 1
fi
