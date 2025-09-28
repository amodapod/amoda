#!/usr/bin/env bash
# AMODA Tool Wrapper: Nikto+ (Enhanced)
# Usage: ./tools/nikto_plus.sh <url> <output_file> [options]
# Enhanced web server scanner with additional checks and reporting

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [options]"
    echo "Example: $0 https://example.com output/nikto_plus -Tuning 1 2 3 5 7 8 -Display V"
    exit 1
fi

URL="$1"
OUTFILE="$2"
shift 2

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the nikto command
NIKTO_CMD=("nikto" "-h" "${URL}")

# Add output options
NIKTO_CMD+=(
    "-output" "${OUTFILE}.nikto.txt"
    "-Format" "txt"
    "-o" "${OUTFILE}.nikto.html"
    "-Format" "htm"
    "-Save" "${OUTFILE}.nikto.csv"
    "-Format" "csv"
)

# Add any additional options
NIKTO_CMD+=("$@")

# Execute the command
echo "Starting Nikto+ scan for ${URL}..."
"${NIKTO_CMD[@]}" 2>&1 | tee "${OUTFILE}.nikto.log"

# Generate additional reports if jq and other tools are available
if command -v jq &> /dev/null && [ -f "${OUTFILE}.nikto.csv" ]; then
    # Convert CSV to JSON for better processing
    if command -v csv2json &> /dev/null; then
        csv2json "${OUTFILE}.nikto.csv" > "${OUTFILE}.nikto.json" 2>/dev/null || true
    fi
    
    # Generate a summary report
    {
        echo "# Nikto+ Scan Summary"
        echo "## Target: ${URL}"
        echo "## Scan Time: $(date)"
        echo ""
        echo "### Critical Findings:"
        grep -i "critical" "${OUTFILE}.nikto.txt" || echo "None"
        echo ""
        echo "### High Severity Findings:"
        grep -i "high" "${OUTFILE}.nikto.txt" | grep -v "highly" || echo "None"
    } > "${OUTFILE}.nikto.summary.md"
fi

echo "Nikto+ scan completed. Results saved to ${OUTFILE}.nikto.*"
