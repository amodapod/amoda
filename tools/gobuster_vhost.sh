#!/usr/bin/env bash
# AMODA Tool Wrapper: Gobuster VHost
# Usage: ./tools/gobuster_vhost.sh <target> <wordlist> <output_file> [threads]
# Virtual host discovery tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <target> <wordlist> <output_file> [threads]"
    echo "Example: $0 example.com /wordlists/vhosts.txt output/vhost_scan 50"
    exit 1
fi

TARGET="$1"
WORDLIST="$2"
OUTFILE="$3"
THREADS="${4:-50}"

# Check if wordlist exists
if [ ! -f "${WORDLIST}" ]; then
    echo "Error: Wordlist not found: ${WORDLIST}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the gobuster command
GOBUSTER_CMD=("gobuster" "vhost" "-u" "https://${TARGET}" "-w" "${WORDLIST}")

# Add common options
GOBUSTER_CMD+=(
    "-t" "${THREADS}"
    "-o" "${OUTFILE}.gobuster_vhost.txt"
    "--append-domain"
    "--no-error"
)

# Execute the command
echo "Starting Gobuster VHost scan for ${TARGET}..."
"${GOBUSTER_CMD[@]}" 2>&1 | tee "${OUTFILE}.gobuster_vhost.log"

echo "Gobuster VHost scan completed. Results saved to ${OUTFILE}.gobuster_vhost.*"
