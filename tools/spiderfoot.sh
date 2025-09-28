#!/usr/bin/env bash
# AMODA Tool Wrapper: SpiderFoot
# Usage: ./tools/spiderfoot.sh <target> <output_file> [options]
# Open Source Intelligence (OSINT) Automation Tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [options]"
    echo "Example: $0 example.com output/spiderfoot --include-all --dns"
    echo "Note: Run 'spiderfoot -l' to see available modules and options."
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Check if SpiderFoot is installed
if ! command -v spiderfoot &> /dev/null; then
    echo "SpiderFoot not found. Installing..."
    pip3 install spiderfoot
fi

# Check if SpiderFoot is running
if ! pgrep -f "spiderfoot" > /dev/null; then
    echo "Starting SpiderFoot server in background..."
    spiderfoot -l 127.0.0.1:5001 >/dev/null 2>&1 &
    SPIDERFOOT_PID=$!
    sleep 5  # Give it time to start
    
    # Set a trap to kill the SpiderFoot process when the script exits
    trap 'kill $SPIDERFOOT_PID 2>/dev/null' EXIT
fi

# Build the spiderfoot command
SPIDERFOOT_CMD=("spiderfoot" "-q" "-u" "http://127.0.0.1:5001" "-s" "${TARGET}")

# Add output options
SPIDERFOOT_CMD+=(
    "-o" "csv"
    "-H" "${OUTPUT_DIR}"
    "-r" "${OUTFILE}.spiderfoot"
)

# Add any additional options
SPIDERFOOT_CMD+=("$@")

# Execute the command
echo "Starting SpiderFoot scan for target: ${TARGET}"
"${SPIDERFOOT_CMD[@]}" 2>&1 | tee "${OUTFILE}.spiderfoot.log"

# Convert CSV to more readable format if csvkit is installed
if command -v csvlook &> /dev/null; then
    if [ -f "${OUTFILE}.spiderfoot.csv" ]; then
        csvlook "${OUTFILE}.spiderfoot.csv" > "${OUTFILE}.spiderfoot.txt" 2>/dev/null || true
    fi
fi

echo "SpiderFoot scan completed. Results saved to ${OUTFILE}.spiderfoot.*"
