#!/usr/bin/env bash
# AMODA Tool Wrapper: subjack
# Usage: ./tools/subjack.sh <domains_file> <output_file> [threads]
# Subdomain Takeover Detection

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domains_file> <output_file> [threads]"
    echo "Example: $0 domains.txt output/subjack_scan 100"
    exit 1
fi

DOMAINS_FILE="$1"
OUTFILE="$2"
THREADS="${3:-100}"

# Check if domains file exists
if [ ! -f "${DOMAINS_FILE}" ]; then
    echo "Error: Domains file not found: ${DOMAINS_FILE}" >&2
    exit 1
fi

# Run subjack with specified parameters
subjack \
    -w "${DOMAINS_FILE}" \
    -t "${THREADS}" \
    -o "${OUTFILE}.subjack.json" \
    -a \
    -ssl \
    -v \
    -c "/path/to/fingerprints.json" 2>/dev/null || true

# Check if fingerprints.json exists in common locations
if [ ! -f "/path/to/fingerprints.json" ]; then
    if [ -f "$(which subjack | xargs dirname)/fingerprints.json" ]; then
        # Use fingerprints.json from subjack's directory
        subjack \
            -w "${DOMAINS_FILE}" \
            -t "${THREADS}" \
            -o "${OUTFILE}.subjack.json" \
            -a \
            -ssl \
            -v \
            -c "$(which subjack | xargs dirname)/fingerprints.json" 2>/dev/null || true
    else
        echo "Warning: fingerprints.json not found. Subjack may not work properly."
        echo "Please specify the correct path to fingerprints.json in the script."
    fi
fi

echo "Subjack scan completed. Results saved to ${OUTFILE}.subjack.json"
