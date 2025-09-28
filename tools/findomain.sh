#!/usr/bin/env bash
# AMODA Tool Wrapper: findomain
# Usage: ./tools/findomain.sh <target> <output_file> [threads]

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Execute the findomain command
findomain -t "${TARGET}" -u "${OUTFILE}.findomain"
