#!/usr/bin/env bash
# AMODA Tool Wrapper: dalfox
# Usage: ./tools/dalfox.sh <url_or_file> <output_file> [threads]
# XSS scanning tool

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Check if target is a file or URL
if [ -f "${TARGET}" ]; then
    # If input is a file, use file mode
    dalfox file "${TARGET}" \
        --silence \
        --only-poc r \
        --skip-greeting \
        --skip-mining-all \
        --skip-mining-dict \
        --skip-bav \
        -o "${OUTFILE}.dalfox.json" \
        --format json \
        --worker ${THREADS}
else
    # If input is a URL, use URL mode
    dalfox url "${TARGET}" \
        --silence \
        --only-poc r \
        --skip-greeting \
        --skip-mining-all \
        --skip-mining-dict \
        --skip-bav \
        -o "${OUTFILE}.dalfox.json" \
        --format json \
        --worker ${THREADS}
fi

echo "Dalfox scan completed. Results saved to ${OUTFILE}.dalfox.json"
