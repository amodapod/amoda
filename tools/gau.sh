#!/usr/bin/env bash
# AMODA Tool Wrapper: gau (Get All URLs)
# Usage: ./tools/gau.sh <domain> <output_file> [options]
# Fetch known URLs from various sources for a given domain

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domain> <output_file> [options]"
    echo "Example: $0 example.com output/urls --subs"
    exit 1
fi

DOMAIN="$1"
OUTFILE="$2"
shift 2

# Run gau with specified options
gau "${DOMAIN}" "$@" | sort -u > "${OUTFILE}.gau.txt"

# Count and display results
COUNT=$(wc -l < "${OUTFILE}.gau.txt")
echo "Found ${COUNT} unique URLs for ${DOMAIN}"
echo "Results saved to ${OUTFILE}.gau.txt"
