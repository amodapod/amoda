#!/usr/bin/env bash
# AMODA Tool Wrapper: Gitleaks
# Usage: ./tools/gitleaks.sh <repo_path> <output_file> [options]
# Detect hardcoded secrets like passwords, API keys, and tokens in git repos

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <repo_path> <output_file> [options]"
    echo "Example: $0 /path/to/repo output/gitleaks_scan --verbose"
    exit 1
fi

REPO_PATH="$1"
OUTFILE="$2"
shift 2

# Check if repo path exists
if [ ! -d "${REPO_PATH}/.git" ]; then
    echo "Error: Not a valid git repository: ${REPO_PATH}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the gitleaks command
GITLEAKS_CMD=("gitleaks" "--path" "${REPO_PATH}")

# Add output options
GITLEAKS_CMD+=(
    "--report" "${OUTFILE}.gitleaks.json"
    "--report-format" "json"
    "--verbose"
)

# Add any additional options
GITLEAKS_CMD+=("$@")

# Execute the command
echo "Starting Gitleaks scan on ${REPO_PATH}..."
"${GITLEAKS_CMD[@]}" 2>&1 | tee "${OUTFILE}.gitleaks.log"

# Generate HTML report if jq is available
if command -v jq &> /dev/null; then
    if [ -f "${OUTFILE}.gitleaks.json" ]; then
        jq '.' "${OUTFILE}.gitleaks.json" >/dev/null 2>&1 && \
        echo "<html><body><h1>Gitleaks Report</h1><pre>$(jq -C '.' "${OUTFILE}.gitleaks.json")</pre></body></html>" > "${OUTFILE}.gitleaks.html"
    fi
fi

echo "Gitleaks scan completed. Results saved to ${OUTFILE}.gitleaks.*"
