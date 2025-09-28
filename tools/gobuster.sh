#!/usr/bin/env bash
# AMODA Tool Wrapper: gobuster
# Usage: ./tools/gobuster.sh <url> <output_file> [wordlist] [threads]
# Note: This is a basic directory brute-forcing tool. Use with caution.

set -euo pipefail
IFS=$'\n\t'

URL="$1"
OUTFILE="$2"
WORDLIST="${3:-/usr/share/wordlists/dirb/common.txt}"
THREADS="${4:-10}"

# Run gobuster with safe defaults
gobuster dir -u "${URL}" \
    -w "${WORDLIST}" \
    -t "${THREADS}" \
    -o "${OUTFILE}.gobuster.txt"

echo "Gobuster scan completed. Results saved to ${OUTFILE}.gobuster.txt"
