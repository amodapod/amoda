#!/usr/bin/env bash
# AMODA Tool Wrapper: naabu
# Usage: sudo ./tools/naabu.sh <target> <output_file> [ports] [rate]
# Fast port scanner with service detection

set -euo pipefail
IFS=$'\n\t'

# Check for root privileges
if [ "$(id -u)" -ne 0 ]; then
    echo "Error: naabu requires root privileges for SYN scan. Please run with sudo." >&2
    echo "Alternatively, use TCP connect scan without root: naabu -c" >&2
    exit 1
fi

if [ "$#" -lt 2 ]; then
    echo "Usage: sudo $0 <target> <output_file> [ports] [rate]"
    echo "Example: sudo $0 192.168.1.0/24 output/naabu_scan "80,443,8000-9000" 1000"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
PORTS="${3:-}"
RATE="${4:-1000}"  # packets per second

# Build the naabu command
NAABU_CMD=("naabu" "-host" "${TARGET}" "-rate" "${RATE}")

# Add ports if specified
if [ -n "${PORTS}" ]; then
    NAABU_CMD+=("-p" "${PORTS}")
fi

# Add output options
NAABU_CMD+=(
    "-o" "${OUTFILE}.naabu.txt"
    "-json"
    "-oJ" "${OUTFILE}.naabu.json"
    "-nmap"
    "-nmap-cli" "nmap -sV -sC -oA ${OUTFILE}_nmap"
)

# Execute the command
echo "Starting naabu scan... (This may take a while)"
"${NAABU_CMD[@]}"

echo "Naabu scan completed. Results saved to ${OUTFILE}.naabu.*"
