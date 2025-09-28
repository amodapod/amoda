#!/usr/bin/env bash
# AMODA Tool Wrapper: gitrob
# Usage: ./tools/gitrob.sh <target> <output_dir> [options]
# Find sensitive information in GitHub repositories

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <organization/username> <output_dir> [options]"
    echo "Example: $0 octocat output/gitrob --no-repository-forking"
    echo "Note: GITHUB_TOKEN environment variable must be set"
    exit 1
fi

TARGET="$1"
OUTDIR="$2"
shift 2

# Check if GitHub token is set
if [ -z "${GITHUB_TOKEN:-}" ]; then
    echo "Error: GITHUB_TOKEN environment variable is not set" >&2
    echo "Please set it with: export GITHUB_TOKEN=your_github_token" >&2
    exit 1
fi

# Create output directory if it doesn't exist
mkdir -p "${OUTDIR}"

# Run gitrob with specified parameters
gitrob analyze "${TARGET}" \
    --no-banner \
    --no-server \
    --threads 4 \
    --max-file-size 5242880 \
    --commit-depth 50 \
    --output "${OUTDIR}/gitrob.json" \
    "$@"

# Generate HTML report if the JSON file was created
if [ -f "${OUTDIR}/gitrob.json" ]; then
    gitrob report "${OUTDIR}/gitrob.json" --output "${OUTDIR}/gitrob.html"
    echo "Gitrob scan completed. View the report at ${OUTDIR}/gitrob.html"
else
    echo "Gitrob scan completed, but no JSON output was generated."
fi
