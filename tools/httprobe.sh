#!/usr/bin/env bash
# AMODA Tool Wrapper: httprobe
# Usage: ./tools/httprobe.sh <domains_file> <output_file> [concurrency]
# Find active web servers from a list of domains

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domains_file> <output_file> [concurrency]"
    echo "Example: $0 domains.txt output/active_http 50"
    exit 1
fi

INPUT_FILE="$1"
OUTFILE="$2"
CONCURRENCY="${3:-50}"

# Check if input file exists
if [ ! -f "${INPUT_FILE}" ]; then
    echo "Error: Input file not found: ${INPUT_FILE}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Check if httprobe is installed
if ! command -v httprobe &> /dev/null; then
    echo "Error: httprobe not found. Install it with 'go install github.com/tomnomnom/httprobe@latest'" >&2
    exit 1
fi

# Execute httprobe
echo "Probing for active HTTP/HTTPS servers..."
cat "${INPUT_FILE}" | httprobe -c ${CONCURRENCY} -p http:81 -p http:3000 -p https:8443 -p http:8080 -p https:8443 2>&1 | tee "${OUTFILE}.txt"

# Process results
ACTIVE_COUNT=$(wc -l < "${OUTFILE}.txt")
echo "Found ${ACTIVE_COUNT} active web servers"

# Generate additional outputs
{
    echo "# Active Web Servers Report"
    echo "Generated: $(date)"
    echo "Input File: ${INPUT_FILE}"
    echo "Total Active: ${ACTIVE_COUNT}"
    echo ""
    echo "## Active Endpoints:"
    cat "${OUTFILE}.txt"
} > "${OUTFILE}.md"

# Create a simple HTML report
{
    echo "<html><head><title>HTTP Probe Results</title>"
    echo "<style>body{font-family: monospace; margin: 2em;}</style></head>"
    echo "<body><h1>Active Web Servers Report</h1>"
    echo "<p>Generated: $(date)</p>"
    echo "<p>Input File: ${INPUT_FILE}</p>"
    echo "<p>Total Active: ${ACTIVE_COUNT}</p>"
    echo "<h2>Active Endpoints:</h2>"
    echo "<pre>"
    cat "${OUTFILE}.txt"
    echo "</pre></body></html>"
} > "${OUTFILE}.html"

echo "Results saved to ${OUTFILE}.{txt,md,html}"
