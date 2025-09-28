#!/usr/bin/env bash
# AMODA Tool Wrapper: nuclei
# Usage: ./tools/nuclei.sh <target> <output_file> [threads]

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Run nuclei with safe defaults (info and low severity only)
nuclei -target "${TARGET}" \
    -severity low,info \
    -rate-limit 100 \
    -concurrency ${THREADS} \
    -json \
    -o "${OUTFILE}.nuclei.json"

echo "Nuclei scan completed. Results saved to ${OUTFILE}.nuclei.json"
