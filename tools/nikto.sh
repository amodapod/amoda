#!/usr/bin/env bash
# AMODA Tool Wrapper: Nikto
# Usage: ./tools/nikto.sh <url> <output_file> [options]
# Web server scanner

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [options]"
    echo "Example: $0 https://example.com output/nikto_scan -Tuning 1 2 3 5 7 8"
    exit 1
fi

URL="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the nikto command
NIKTO_CMD=("nikto" "-h" "${URL}")

# Add output options
NIKTO_CMD+=(
    "-output" "${OUTFILE}.nikto.txt"
    "-Format" "txt"
    "-o" "${OUTFILE}.nikto.html"
    "-Format" "htm"
)

# Add any additional options
NIKTO_CMD+=("$@")

# Execute the command
echo "Starting Nikto scan for ${URL}..."
"${NIKTO_CMD[@]}" 2>&1 | tee "${OUTFILE}.nikto.log"

echo "Nikto scan completed. Results saved to ${OUTFILE}.nikto.*"
