#!/usr/bin/env bash
# AMODA Tool Wrapper: Advanced FFuF
# Usage: ./tools/ffuf_advanced.sh <url> <wordlist> <output_dir> [options]
# Advanced web fuzzing with FFuF

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <url> <wordlist> <output_dir> [options]"
    echo "Example: $0 'https://example.com/FUZZ' /wordlists/common.txt output/ffuf_scan -e .php,.html,.bak -t 50"
    exit 1
fi

URL="$1"
WORDLIST="$2"
OUTPUT_DIR="$3"
shift 3

# Check if wordlist exists
if [ ! -f "${WORDLIST}" ]; then
    echo "Error: Wordlist not found: ${WORDLIST}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
mkdir -p "${OUTPUT_DIR}"

# Generate timestamp for this scan
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
SCAN_NAME="ffuf_${TIMESTAMP}"

# Build the FFuF command
FFUF_CMD=("ffuf" "-u" "${URL}" "-w" "${WORDLIST}")

# Add output options
FFUF_CMD+=(
    "-o" "${OUTPUT_DIR}/${SCAN_NAME}.json"
    "-of" "json"
    "-od" "${OUTPUT_DIR}"
    "-s"
    "-v"
)

# Add common options if not already specified
if ! [[ " $* " =~ \ -e\  ]]; then
    FFUF_CMD+=("-e" ".php,.html,.js,.json,.bak")
fi

if ! [[ " $* " =~ \ -t\  ]]; then
    FFUF_CMD+=("-t" "50")
fi

# Add any additional options
FFUF_CMD+=("$@")

# Execute the command
echo "Starting FFuF scan..."
"${FFUF_CMD[@]}" 2>&1 | tee "${OUTPUT_DIR}/${SCAN_NAME}.log"

# Process results
if [ -f "${OUTPUT_DIR}/${SCAN_NAME}.json" ]; then
    # Generate a simple HTML report
    {
        echo "<html><head><title>FFuF Scan Report</title>"
        echo "<style>"
        echo "body{font-family: Arial, sans-serif; margin: 2em;}"
        echo "table{border-collapse: collapse; width: 100%;}"
        echo "th,td{padding: 8px; text-align: left; border-bottom: 1px solid #ddd;}"
        echo "tr:hover{background-color: #f5f5f5;}"
        echo "</style></head>"
        echo "<body><h1>FFuF Scan Report</h1>"
        echo "<p>Generated: $(date)</p>"
        echo "<p>Target: ${URL}</p>"
        echo "<p>Wordlist: ${WORDLIST}</p>"
        
        # Extract and display results
        RESULTS=$(jq -r '.results | length' "${OUTPUT_DIR}/${SCAN_NAME}.json" 2>/dev/null || echo "0")
        echo "<p>Total Results: ${RESULTS}</p>"
        
        if [ "${RESULTS}" -gt 0 ]; then
            echo "<h2>Results:</h2>"
            echo "<table><tr><th>Status</th><th>Length</th><th>URL</th></tr>"
            jq -r '.results[] | "<tr><td>\(.status)</td><td>\(.length)</td><td><a href=\"\(.url)\" target=\"_blank\">\(.url)</a></td></tr>"' "${OUTPUT_DIR}/${SCAN_NAME}.json" 2>/dev/null
            echo "</table>"
        fi
        
        echo "</body></html>"
    } > "${OUTPUT_DIR}/${SCAN_NAME}.html"
    
    # Generate a text summary
    {
        echo "FFuF Scan Report"
        echo "==============="
        echo "Generated: $(date)"
        echo "Target: ${URL}"
        echo "Wordlist: ${WORDLIST}"
        echo "Total Results: ${RESULTS}"
        echo ""
        echo "Results:"
        echo "--------"
        jq -r '.results[] | "\(.status) [\(.length)] \(.url)"' "${OUTPUT_DIR}/${SCAN_NAME}.json" 2>/dev/null
    } > "${OUTPUT_DIR}/${SCAN_NAME}_summary.txt"
    
    echo "FFuF scan completed. Results saved to ${OUTPUT_DIR}/${SCAN_NAME}.*"
fi
