#!/usr/bin/env bash
# AMODA Tool Wrapper: subfinder
# Usage: ./tools/subfinder.sh <target> <output_file> [threads]

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Execute the subfinder command
subfinder -d "${TARGET}" -silent > "${OUTFILE}.subfinder"
