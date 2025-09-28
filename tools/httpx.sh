#!/usr/bin/env bash
# AMODA Tool Wrapper: httpx
# Usage: ./tools/httpx.sh <input_file> <output_file> [threads]
# Note: Input file should contain list of URLs or domains

set -euo pipefail
IFS=$'\n\t'

INPUT_FILE="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Basic httpx scan with common options
httpx -l "${INPUT_FILE}" \
    -silent \
    -status-code \
    -title \
    -tech-detect \
    -follow-redirects \
    -threads "${THREADS}" \
    -json \
    -o "${OUTFILE}.httpx.json"

echo "Httpx scan completed. Results saved to ${OUTFILE}.httpx.json"
