#!/usr/bin/env bash
# AMODA Tool Wrapper: LinPEAS
# Usage: ./tools/linpeas.sh <output_file> [options]
# Linux Privilege Escalation Awesome Script

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <output_file> [options]"
    echo "Example: $0 output/linpeas_scan --report"
    echo "Note: This script should be run on the target Linux system."
    exit 1
fi

OUTFILE="$1"
shift 1

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Check if we're on Linux
if [ "$(uname -s)" != "Linux" ]; then
    echo "Error: This script must be run on a Linux system." >&2
    echo "For remote systems, transfer linpeas.sh to the target and run it directly."
    exit 1
fi

# Check if linpeas.sh exists in the tools directory
LINPEAS_PATH="./tools/linpeas.sh"
if [ ! -f "${LINPEAS_PATH}" ]; then
    echo "Downloading LinPEAS..."
    wget -q "https://github.com/carlospolop/PEASS-ng/releases/latest/download/linpeas.sh" -O "${LINPEAS_PATH}"
    chmod +x "${LINPEAS_PATH}"
fi

# Build the linpeas command
LINPEAS_CMD=("${LINPEAS_PATH}" "-s")

# Add output options
LINPEAS_CMD+=(
    "-o" "${OUTFILE}.linpeas.txt"
    "-r" "${OUTFILE}.linpeas.report.html"
    "--nocolor"
)

# Add any additional options
LINPEAS_CMD+=("$@")

# Execute the command with root privileges if possible
if [ "$(id -u)" -eq 0 ]; then
    echo "Running LinPEAS with root privileges..."
    "${LINPEAS_CMD[@]}" 2>&1 | tee "${OUTFILE}.linpeas.log"
else
    echo "Running LinPEAS with limited privileges (run as root for full scan)..."
    "${LINPEAS_CMD[@]}" 2>&1 | tee "${OUTFILE}.linpeas.log"
fi

echo "LinPEAS scan completed. Results saved to ${OUTFILE}.linpeas.*"
