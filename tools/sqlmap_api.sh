#!/usr/bin/env bash
# AMODA Tool Wrapper: SQLMap API
# Usage: ./tools/sqlmap_api.sh <url> <output_file> [options]
# Automated SQL injection tool with API support

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [options]"
    echo "Example: $0 'http://example.com/vuln.php?id=1' output/sqlmap_api --batch --level=5 --risk=3"
    echo "WARNING: This tool performs intrusive testing. Use only on authorized systems."
    exit 1
fi

URL="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Start SQLMap API server if not running
if ! pgrep -f "python.*sqlmapapi.py" > /dev/null; then
    echo "Starting SQLMap API server..."
    sqlmapapi -s >/dev/null 2>&1 &
    SQLMAP_PID=$!
    sleep 5  # Give it time to start
    
    # Set a trap to kill the SQLMap API process when the script exits
    trap 'kill $SQLMAP_PID 2>/dev/null' EXIT
fi

# Build the sqlmap command
SQLMAP_CMD=("sqlmap" "-u" "${URL}")

# Add output options
SQLMAP_CMD+=(
    "--batch"
    "--output-dir" "${OUTPUT_DIR}"
    "--dump-format=CSV"
)

# Add any additional options
SQLMAP_CMD+=("$@")

# Execute the command
echo "Starting SQLMap scan..."
"${SQLMAP_CMD[@]}" 2>&1 | tee "${OUTFILE}.sqlmap.log"

# Check for results
if [ -f "${OUTPUT_DIR}/output" ]; then
    mv "${OUTPUT_DIR}/output" "${OUTFILE}.sqlmap.txt"
    echo "Vulnerabilities found! Check ${OUTFILE}.sqlmap.txt for details."
else
    echo "No SQL injection vulnerabilities found."
fi

echo "SQLMap scan completed. Log saved to ${OUTFILE}.sqlmap.log"
