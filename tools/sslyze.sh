#!/usr/bin/env bash
# AMODA Tool Wrapper: SSLyze
# Usage: ./tools/sslyze.sh <target:port> <output_file> [options]
# Fast and powerful SSL/TLS scanning tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target:port> <output_file> [options]"
    echo "Example: $0 example.com:443 output/sslyze_scan --http_headers"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the sslyze command
SSLYZE_CMD=("sslyze" "--targets_in" "/dev/stdin")

# Add output options
SSLYZE_CMD+=(
    "--json_out" "${OUTFILE}.sslyze.json"
    "--text_out" "${OUTFILE}.sslyze.txt"
)

# Add any additional options
SSLYZE_CMD+=("$@")

# Execute the command
echo "Starting SSLyze scan for ${TARGET}..."
echo "${TARGET}" | "${SSLYZE_CMD[@]}" 2>&1 | tee "${OUTFILE}.sslyze.log"

# Convert JSON to HTML if jq is available
if command -v jq &> /dev/null; then
    if [ -f "${OUTFILE}.sslyze.json" ]; then
        jq '.' "${OUTFILE}.sslyze.json" >/dev/null 2>&1 && \
        echo "<html><body><pre>$(jq -C '.' "${OUTFILE}.sslyze.json")</pre></body></html>" > "${OUTFILE}.sslyze.html"
    fi
fi

echo "SSLyze scan completed. Results saved to ${OUTFILE}.sslyze.*"
