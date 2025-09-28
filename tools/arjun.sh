#!/usr/bin/env bash
# AMODA Tool Wrapper: Arjun
# Usage: ./tools/arjun.sh <url> <output_file> [wordlist]
# HTTP Parameter Discovery Tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [wordlist]"
    echo "Example: $0 'https://example.com/api/endpoint' output/arjun_scan"
    exit 1
fi

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/arjun/db/params.txt}"

# Run Arjun with specified parameters
arjun \
    -u "${URL}" \
    -o "${OUTFILE}.arjun.json" \
    -oJ "${OUTFILE}.arjun.json" \
    -w "${WORDLIST}" \
    --passive \
    --timeout 10 \
    --delay 2

# Convert JSON to more readable format if jq is available
if command -v jq >/dev/null 2>&1; then
    jq -r '.results[] | "\(.url) - \(.params | length) parameters found"' "${OUTFILE}.arjun.json" > "${OUTFILE}.arjun.txt" 2>/dev/null || true
fi

echo "Arjun scan completed. Results saved to ${OUTFILE}.arjun.*"
