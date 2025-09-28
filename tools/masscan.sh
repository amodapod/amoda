#!/usr/bin/env bash
# AMODA Tool Wrapper: masscan
# Usage: ./tools/masscan.sh <target> <output_file> [ports] [rate]
# High-speed port scanner

set -euo pipefail
IFS=$'\n\t'

# Check for root privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "Error: masscan requires root privileges. Please run with sudo." >&2
    exit 1
fi

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [ports] [rate]"
    echo "Example: $0 192.168.1.0/24 output/scan1 "1-65535" 1000"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
PORTS="${3:-1-1000}"
RATE="${4:-1000}"  # packets per second

# Run masscan with specified parameters
masscan "${TARGET}" \
    -p"${PORTS}" \
    --rate "${RATE}" \
    -oG "${OUTFILE}.masscan.gnmap" \
    -oJ "${OUTFILE}.masscan.json"

# Convert to human-readable format
if [ -f "${OUTFILE}.masscan.gnmap" ]; then
    echo ""
    echo "Open ports found:"
    grep -v "^#" "${OUTFILE}.masscan.gnmap" | grep -v "Status: Up"
fi

echo "Masscan completed. Results saved to ${OUTFILE}.masscan.*"
