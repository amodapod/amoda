#!/usr/bin/env bash
# AMODA Tool Wrapper: gau+
# Usage: ./tools/gau_plus.sh <domain> <output_file> [options]
# Fetch known URLs from multiple sources (Wayback Machine, Common Crawl, etc.)

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domain> <output_file> [options]"
    echo "Example: $0 example.com output/urls --subs --threads 10"
    exit 1
fi

DOMAIN="$1"
OUTFILE="$2"
shift 2

# Check if gau is installed
if ! command -v gau &> /dev/null; then
    echo "Error: gau not found. Install it with 'go install github.com/lc/gau/v2/cmd/gau@latest'" >&2
    exit 1
fi

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the gau command
GAU_CMD=("gau" "${DOMAIN}" "--o" "${OUTFILE}.txt" "--json" "${OUTFILE}.json")

# Add any additional options
GAU_CMD+=("$@")

# Execute the command
echo "Fetching URLs for ${DOMAIN}..."
"${GAU_CMD[@]}" 2>&1 | tee "${OUTFILE}.log"

# Process results
if [ -f "${OUTFILE}.txt" ]; then
    # Count unique URLs
    UNIQUE_URLS=$(sort -u "${OUTFILE}.txt" | wc -l)
    echo "Found ${UNIQUE_URLS} unique URLs"
    
    # Extract domains
    cat "${OUTFILE}.txt" | awk -F/ '{print $3}' | sort -u > "${OUTFILE}.domains.txt"
    
    # Generate a simple HTML report
    {
        echo "<html><head><title>URLs for ${DOMAIN}</title>"
        echo "<style>body{font-family: monospace; margin: 2em;}</style></head>"
        echo "<body><h1>URLs for ${DOMAIN}</h1>"
        echo "<p>Generated: $(date)</p>"
        echo "<p>Total Unique URLs: ${UNIQUE_URLS}</p>"
        echo "<h2>Unique Domains:</h2><pre>"
        cat "${OUTFILE}.domains.txt"
        echo "</pre><h2>Sample URLs (first 100):</h2><pre>"
        head -n 100 "${OUTFILE}.txt"
        echo "</pre></body></html>"
    } > "${OUTFILE}.html"
fi

echo "Results saved to ${OUTPUT_DIR}/"
