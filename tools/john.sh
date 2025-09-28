#!/usr/bin/env bash
# AMODA Tool Wrapper: John the Ripper
# Usage: ./tools/john.sh <hash_file> <output_file> [wordlist] [format] [rules]
# Password cracker

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <hash_file> <output_file> [wordlist] [format] [rules]"
    echo "Example: $0 hashes.txt output/john_crack /wordlists/rockyou.txt nt"
    echo "WARNING: This tool is for authorized password recovery only."
    exit 1
fi

HASH_FILE="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/rockyou.txt}"
FORMAT="${4:-}"
RULES="${5:---rules=All}"

# Check if hash file exists
if [ ! -f "${HASH_FILE}" ]; then
    echo "Error: Hash file not found: ${HASH_FILE}" >&2
    exit 1
fi

# Build the john command
JOHN_CMD=("john")

# Add format if specified
if [ -n "${FORMAT}" ]; then
    JOHN_CMD+=("--format=${FORMAT}")
fi

# Add wordlist if specified
if [ -n "${WORDLIST}" ] && [ -f "${WORDLIST}" ]; then
    JOHN_CMD+=("--wordlist=${WORDLIST}")
    JOHN_CMD+=("${RULES}")
fi

# Add input and output files
JOHN_CMD+=(
    "${HASH_FILE}"
    "--session=${OUTFILE##*/}"
    "--pot=${OUTFILE}.pot"
    "--show"
)

# Execute the command
echo "Starting John the Ripper password cracking..."
"${JOHN_CMD[@]}" 2>&1 | tee "${OUTFILE}.john.log"

# Save the results
"${JOHN_CMD[@]%%--show*}" --show > "${OUTFILE}.john.txt" 2>/dev/null || true

echo "John the Ripper completed. Results saved to ${OUTFILE}.john.*"
