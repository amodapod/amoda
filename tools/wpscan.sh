#!/usr/bin/env bash
# AMODA Tool Wrapper: wpscan
# Usage: ./tools/wpscan.sh <url> <output_file> [api_token]
# WordPress vulnerability scanner

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [api_token]"
    echo "Note: API token is optional but recommended for vulnerability database access"
    exit 1
fi

URL="$1"
OUTFILE="$2"
API_TOKEN="${3:-}"

# Build the wpscan command
WPSCAN_CMD=("wpscan" "--url" "${URL}" "--format" "cli-no-color")

# Add API token if provided
if [ -n "${API_TOKEN}" ]; then
    WPSCAN_CMD+=("--api-token" "${API_TOKEN}")
else
    echo "WARNING: Running without API token. Vulnerability database updates will be limited."
fi

# Add output file
WPSCAN_CMD+=("| tee "${OUTFILE}.wpscan.txt")

# Execute the command
eval "${WPSCAN_CMD[*]}"

echo "WPScan completed. Results saved to ${OUTFILE}.wpscan.txt"
