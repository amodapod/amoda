#!/usr/bin/env bash
# AMODA Tool Wrapper: WPScan API
# Usage: ./tools/wpscan_api.sh <url> <output_file> [api_token] [options]
# WordPress vulnerability scanner with API support

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [api_token] [options]"
    echo "Example: $0 https://example.com output/wpscan_scan your_api_token --enumerate vp,vt,tt,cb,dbe"
    echo "Note: API token is required for vulnerability database access"
    exit 1
fi

URL="$1"
OUTFILE="$2"
API_TOKEN="${3:-}"
shift 3

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the wpscan command
WPSCAN_CMD=("wpscan" "--url" "${URL}" "--format" "cli-no-color")

# Add API token if provided
if [ -n "${API_TOKEN}" ]; then
    WPSCAN_CMD+=("--api-token" "${API_TOKEN}")
else
    echo "WARNING: Running without API token. Vulnerability database updates will be limited."
fi

# Add output options
WPSCAN_CMD+=(
    "--output" "${OUTFILE}.wpscan.txt"
    "--format" "json"
    "--output" "${OUTFILE}.wpscan.json"
)

# Add any additional options
WPSCAN_CMD+=("$@")

# Execute the command
echo "Starting WPScan with API..."
"${WPSCAN_CMD[@]}" 2>&1 | tee "${OUTFILE}.wpscan.log"

# Generate HTML report if jq is available
if command -v jq &> /dev/null; then
    if [ -f "${OUTFILE}.wpscan.json" ]; then
        jq '.' "${OUTFILE}.wpscan.json" >/dev/null 2>&1 && \
        echo "<html><body><pre>$(jq -C '.' "${OUTFILE}.wpscan.json")</pre></body></html>" > "${OUTFILE}.wpscan.html"
    fi
fi

echo "WPScan completed. Results saved to ${OUTFILE}.wpscan.*"
