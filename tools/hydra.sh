#!/usr/bin/env bash
# AMODA Tool Wrapper: Hydra
# Usage: ./tools/hydra.sh <target> <service> <output_file> [username] [wordlist] [threads]
# Network logon cracker

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <target> <service> <output_file> [username] [wordlist] [threads]"
    echo "Example: $0 192.168.1.100 ssh output/hydra_ssh root /wordlists/rockyou.txt 16"
    echo "WARNING: This tool is for authorized security testing only. Use responsibly."
    exit 1
fi

TARGET="$1"
SERVICE="$2"
OUTFILE="$3"
USERNAME="${4:-}"
WORDLIST="${5:-/usr/share/wordlists/rockyou.txt}"
THREADS="${6:-16}"

# Check if wordlist exists
if [ ! -f "${WORDLIST}" ]; then
    echo "Error: Wordlist not found: ${WORDLIST}" >&2
    exit 1
fi

# Build the hydra command
HYDRA_CMD=("hydra" "-L" "/dev/null")

# Add username if provided, otherwise use empty login
if [ -n "${USERNAME}" ]; then
    HYDRA_CMD+=("-l" "${USERNAME}")
else
    HYDRA_CMD+=("-L" "-l")
fi

# Add common options
HYDRA_CMD+=(
    "-P" "${WORDLIST}"
    "-t" "${THREADS}"
    "-o" "${OUTFILE}.hydra.txt"
    "-f"
    "-vV"
    "${TARGET}"
    "${SERVICE}"
)

# Execute the command
echo "Starting Hydra ${SERVICE} attack against ${TARGET}"
echo "Using wordlist: ${WORDLIST}"
if [ -n "${USERNAME}" ]; then
    echo "Target username: ${USERNAME}"
else
    echo "Using username list from stdin"
fi

"${HYDRA_CMD[@]}" 2>&1 | tee "${OUTFILE}.hydra.log"

echo "Hydra scan completed. Results saved to ${OUTFILE}.hydra.*"
