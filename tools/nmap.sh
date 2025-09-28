#!/usr/bin/env bash
# AMODA Tool Wrapper: nmap
# Usage: ./tools/nmap.sh <target> <output_file> [threads]
# Note: This is a safe default scan. Customize as needed.

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Safe default nmap scan (top 1000 ports, service detection, no intrusive scans)
nmap -T4 -sS -sV -oA "${OUTFILE}.nmap" "${TARGET}"

echo "Nmap scan completed. Results saved to ${OUTFILE}.nmap.*"
