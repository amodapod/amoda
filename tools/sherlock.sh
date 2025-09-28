#!/usr/bin/env bash
# AMODA Tool Wrapper: Sherlock
# Usage: ./tools/sherlock.sh <username> <output_file> [options]
# Hunt down social media accounts by username across many sites

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <username> <output_file> [options]"
    echo "Example: $0 johndoe output/sherlock_scan --timeout 10 --print-found"
    echo "Note: This tool requires Python 3.6+ and the sherlock package."
    exit 1
fi

USERNAME="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Check if sherlock is installed
if ! command -v sherlock &> /dev/null; then
    echo "Sherlock not found. Installing..."
    pip3 install sherlock-project
fi

# Build the sherlock command
SHERLOCK_CMD=("sherlock" "--timeout" "10" "--print-found" "--folderoutput" "${OUTPUT_DIR}")

# Add any additional options
SHERLOCK_CMD+=("$@")

# Add the username (must be the last argument)
SHERLOCK_CMD+=("${USERNAME}")

# Execute the command
echo "Starting Sherlock scan for username: ${USERNAME}"
"${SHERLOCK_CMD[@]}" 2>&1 | tee "${OUTFILE}.sherlock.log"

# Check for results
RESULT_FILE="${OUTPUT_DIR}/${USERNAME}.txt"
if [ -f "${RESULT_FILE}" ]; then
    echo "\nFound accounts:"
    cat "${RESULT_FILE}"
    mv "${RESULT_FILE}" "${OUTFILE}.sherlock.txt"
else
    echo "\nNo accounts found for username: ${USERNAME}"
fi

echo "Sherlock scan completed. Results saved to ${OUTFILE}.sherlock.*"
