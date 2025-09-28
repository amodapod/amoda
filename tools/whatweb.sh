#!/usr/bin/env bash
# AMODA Tool Wrapper: whatweb
# Usage: ./tools/whatweb.sh <target> <output_file> [aggression_level]
# Web technology identification tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [aggression_level]"
    echo "Aggression levels: 1-4 (1=stealthy, 4=aggressive)"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
AGGRESSION="${3:-1}"  # Default to stealthy

# Run whatweb with specified aggression level
whatweb "${TARGET}" \
    --color=never \
    --aggression="${AGGRESSION}" \
    --log-json="${OUTFILE}.whatweb.json" \
    --log-brief="${OUTFILE}.whatweb.txt"

# Print summary
if [ -f "${OUTFILE}.whatweb.txt" ]; then
    echo ""
    echo "WhatWeb Results:"
    cat "${OUTFILE}.whatweb.txt"
fi

echo "WhatWeb scan completed. Results saved to ${OUTFILE}.whatweb.*"
