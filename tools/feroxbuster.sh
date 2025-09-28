#!/usr/bin/env bash
# AMODA Tool Wrapper: feroxbuster
# Usage: ./tools/feroxbuster.sh <url> <output_file> [wordlist] [extensions] [threads]
# Fast, recursive content discovery tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [wordlist] [extensions] [threads]"
    echo "Example: $0 https://example.com output/ferox1 /wordlists/common.txt "php,html" 50"
    exit 1
fi

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/dirb/common.txt}"
EXTENSIONS="${4:-}"
THREADS="${5:-50}"

# Build the feroxbuster command
FEROCMD=("feroxbuster" "--url" "${URL}" "--wordlist" "${WORDLIST}")

# Add extensions if provided
if [ -n "${EXTENSIONS}" ]; then
    FEROCMD+=("--extensions" "${EXTENSIONS}")
fi

# Add common options
FEROCMD+=(
    "--output" "${OUTFILE}.ferox.json"
    "--json"
    "--threads" "${THREADS}"
    "--no-state"
    "--auto-tune"
    "--timeout" "10"
    "--dont-scan" "/logout,/logoff,/exit"
)

# Execute the command
"${FEROCMD[@]}"

echo "Feroxbuster scan completed. Results saved to ${OUTFILE}.ferox.json"
