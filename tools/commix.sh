#!/usr/bin/env bash
# AMODA Tool Wrapper: Commix
# Usage: ./tools/commix.sh <url> <output_file> [options]
# Automated All-in-One OS Command Injection and Exploitation Tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [options]"
    echo "Example: $0 'http://example.com/vuln.php?id=1' output/commix_scan --batch --all"
    echo "WARNING: This tool performs intrusive testing. Use only on systems you own or have permission to test."
    exit 1
fi

URL="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the commix command
COMMIX_CMD=("commix" "--url" "${URL}")

# Add output options
COMMIX_CMD+=(
    "--output-dir" "${OUTPUT_DIR}"
    "--batch"
    "--verbose"
    "--skip-calc"
)

# Add any additional options
COMMIX_CMD+=("$@")

# Execute the command
echo "Starting Commix scan... (This may take a while)"
"${COMMIX_CMD[@]}" 2>&1 | tee "${OUTFILE}.commix.log"

# Check if any results were found
if [ -f "${OUTPUT_DIR}/log.txt" ]; then
    mv "${OUTPUT_DIR}/log.txt" "${OUTFILE}.commix.txt"
    echo "Vulnerabilities found! Check ${OUTFILE}.commix.txt for details."
else
    echo "No command injection vulnerabilities found."
fi

echo "Commix scan completed. Log saved to ${OUTFILE}.commix.log"
