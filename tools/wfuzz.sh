#!/usr/bin/env bash
# AMODA Tool Wrapper: wfuzz
# Usage: ./tools/wfuzz.sh <url> <output_file> [wordlist] [threads] [extensions]
# Web application fuzzer

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [wordlist] [threads] [extensions]"
    echo "Example: $0 'https://example.com/FUZZ' output/wfuzz1 /wordlists/common.txt 50 'php,asp,aspx'"
    exit 1
fi

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/wfuzz/general/common.txt}"
THREADS="${4:-50}"
EXTENSIONS="${5:-}"

# Build the wfuzz command
WFUZZ_CMD=("wfuzz" "-c" "-z" "file,${WORDLIST}" "--hc" "404" "-t" "${THREADS}")

# Add extensions if provided
if [ -n "${EXTENSIONS}" ]; then
    IFS=',' read -ra EXT_ARRAY <<< "${EXTENSIONS}"
    for ext in "${EXT_ARRAY[@]}"; do
        WFUZZ_CMD+=("-e" "${ext}")
    done
fi

# Add output options
WFUZZ_CMD+=(
    "-f" "${OUTFILE}.wfuzz.txt,default"
    "-o" "json"
    "--output-json" "${OUTFILE}.wfuzz.json"
    "${URL}"
)

# Execute the command
echo "Starting wfuzz scan..."
"${WFUZZ_CMD[@]}" 2>&1 | tee "${OUTFILE}.wfuzz.log"

echo "Wfuzz scan completed. Results saved to ${OUTFILE}.wfuzz.*"
