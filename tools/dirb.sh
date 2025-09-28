#!/usr/bin/env bash
# AMODA Tool Wrapper: dirb
# Usage: ./tools/dirb.sh <url> <output_file> [wordlist] [extensions]
# Web Content Scanner

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [wordlist] [extensions]"
    echo "Example: $0 https://example.com output/dirb1 /wordlists/common.txt "-X .php,.html""
    exit 1
fi

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/dirb/common.txt}"
EXTENSIONS="${4:--X .php,.html,.bak}"  # Default extensions if not specified

# Run dirb with specified parameters
dirb "${URL}" "${WORDLIST}" \
    -o "${OUTFILE}.dirb.txt" \
    ${EXTENSIONS} \
    -N 503 \
    -r \
    -z 100

# Generate a cleaner output
grep -E '^\+\-\[' "${OUTFILE}.dirb.txt" > "${OUTFILE}.dirb_clean.txt" 2>/dev/null || true

echo "DIRB scan completed. Results saved to ${OUTFILE}.dirb*"
