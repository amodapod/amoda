#!/usr/bin/env bash
# AMODA Tool Wrapper: hakrawler
# Usage: ./tools/hakrawler.sh <url> <output_file> [depth] [scope]
# Fast web crawler for endpoints and URLs

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [depth] [scope]"
    echo "Example: $0 https://example.com output/hak_crawl 2 example.com"
    exit 1
fi

URL="$1"
OUTFILE="$2"
DEPTH="${3:-2}"
SCOPE="${4:-}"

# Build the hakrawler command
HAK_CMD=("hakrawler" "-url" "${URL}" "-depth" "${DEPTH}")

# Add scope if specified
if [ -n "${SCOPE}" ]; then
    HAK_CMD+=("-d" "${SCOPE}")
fi

# Add output options
HAK_CMD+=(
    "-plain"
    "-nocolor"
    "-outdir" "$(dirname "${OUTFILE}")"
    "-o" "${OUTFILE}.hakrawler.txt"
)

# Execute the command
echo "Starting hakrawler crawl..."
"${HAK_CMD[@]}" | sort -u > "${OUTFILE}.hakrawler_urls.txt"

echo "Hakrawler crawl completed. Results saved to ${OUTFILE}.hakrawler*"
