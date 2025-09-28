#!/usr/bin/env bash
# AMODA Tool Wrapper: ffuf
# Usage: ./tools/ffuf.sh <url> <output_file> [wordlist] [extensions] [threads]
# Fast web fuzzer

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [wordlist] [extensions] [threads]"
    echo "Example: $0 https://example.com/FUZZ output/scan1 /path/to/wordlist.txt "php,html" 20"
    exit 1
fi

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/dirb/common.txt}"
EXTENSIONS="${4:-}"
THREADS="${5:-20}"

# Build the ffuf command
FFUF_CMD=("ffuf" "-u" "${URL}" "-w" "${WORDLIST}")

# Add extensions if provided
if [ -n "${EXTENSIONS}" ]; then
    FFUF_CMD+=("-e" "${EXTENSIONS}")
fi

# Add common options
FFUF_CMD+=(
    "-o" "${OUTFILE}.ffuf.json"
    "-of" "json"
    "-t" "${THREADS}"
    "-s"
    "-v"
)

# Execute the command
"${FFUF_CMD[@]}"

echo "Ffuf scan completed. Results saved to ${OUTFILE}.ffuf.json"
