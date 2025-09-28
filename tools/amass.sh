#!/usr/bin/env bash
# AMODA Tool Wrapper: amass
# Usage: ./tools/amass.sh <target> <output_file> [threads]

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"  # Default to 10 threads if not specified

# Execute the amass command
amass enum -passive -d "${TARGET}" -o "${OUTFILE}.amass"
