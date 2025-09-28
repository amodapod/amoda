#!/usr/bin/env bash
# AMODA Tool Wrapper: waybackurls
# Usage: ./tools/waybackurls.sh <domain> <output_file> [options]
# Fetch URLs from the Wayback Machine for a given domain

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domain> <output_file> [options]"
    echo "Example: $0 example.com output/wayback_urls"
    exit 1
fi

DOMAIN="$1"
OUTFILE="$2"
shift 2

# Run waybackurls with specified options
waybackurls "${DOMAIN}" "$@" | sort -u > "${OUTFILE}.waybackurls.txt"

# Count and display results
COUNT=$(wc -l < "${OUTFILE}.waybackurls.txt")
echo "Found ${COUNT} unique URLs from Wayback Machine for ${DOMAIN}"
echo "Results saved to ${OUTFILE}.waybackurls.txt"
