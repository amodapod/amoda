#!/usr/bin/env bash
# AMODA Tool Wrapper: testssl.sh
# Usage: ./tools/testssl.sh <target> <output_dir>
# Comprehensive SSL/TLS testing tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target:port> <output_dir>"
    echo "Example: $0 example.com:443 output/ssl_scan"
    exit 1
fi

TARGET="$1"
OUTDIR="$2"
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
OUTFILE="${OUTDIR}/testssl_${TARGET//:/_}_${TIMESTAMP}"

# Create output directory if it doesn't exist
mkdir -p "${OUTDIR}"

# Run testssl.sh with common parameters
testssl.sh \
    --warnings off \
    --color 0 \
    --fast \
    --parallel \
    --log "${OUTFILE}.log" \
    --jsonfile "${OUTFILE}.json" \
    --csv "${OUTFILE}.csv" \
    "${TARGET}" \
    > "${OUTFILE}.txt"

echo "testssl.sh scan completed. Results saved to ${OUTFILE}.*"
