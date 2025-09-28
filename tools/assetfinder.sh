#!/usr/bin/env bash
# AMODA Tool Wrapper: assetfinder
# Usage: ./tools/assetfinder.sh <target> <output_file> [threads]

set -euo pipefail
IFS=$'\n\t'

TARGET="$1"
OUTFILE="$2"
THREADS="${3:-10}"

# Execute the assetfinder command
assetfinder --subs-only "${TARGET}" >> "${OUTFILE}.assetfinder"
