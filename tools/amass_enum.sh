#!/usr/bin/env bash
# AMODA Tool Wrapper: Amass Enumeration
# Usage: ./tools/amass_enum.sh <domain> <output_dir> [options]
# In-depth subdomain enumeration with Amass

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <domain> <output_dir> [options]"
    echo "Example: $0 example.com output/amass -passive -src -ip"
    exit 1
fi

DOMAIN="$1"
OUTPUT_DIR="$2"
shift 2

# Create output directory if it doesn't exist
mkdir -p "${OUTPUT_DIR}"

# Build the amass command
AMASS_CMD=("amass" "enum" "-d" "${DOMAIN}")

# Add output options
AMASS_CMD+=(
    "-o" "${OUTPUT_DIR}/amass.txt"
    "-json" "${OUTPUT_DIR}/amass.json"
    "-dir" "${OUTPUT_DIR}/amass"
)

# Add any additional options
AMASS_CMD+=("$@")

# Execute the command
echo "Starting Amass enumeration for ${DOMAIN}..."
"${AMASS_CMD[@]}" 2>&1 | tee "${OUTPUT_DIR}/amass.log"

# Generate additional reports
if [ -f "${OUTPUT_DIR}/amass.json" ]; then
    # Count unique subdomains
    UNIQUE_SUBDOMAINS=$(jq '.name' "${OUTPUT_DIR}/amass.json" | sort -u | wc -l)
    echo "Found ${UNIQUE_SUBDOMAINS} unique subdomains"
    
    # Extract IP addresses
    jq -r '.addr[]?' "${OUTPUT_DIR}/amass.json" 2>/dev/null | sort -u > "${OUTPUT_DIR}/ips.txt"
    
    # Create a simple HTML report
    {
        echo "<html><body>"
        echo "<h1>Amass Report for ${DOMAIN}</h1>"
        echo "<p>Scan completed: $(date)</p>"
        echo "<h2>Subdomains (${UNIQUE_SUBDOMAINS}):</h2>"
        echo "<pre>"
        jq -r '.name' "${OUTPUT_DIR}/amass.json" | sort -u
        echo "</pre>"
        echo "</body></html>"
    } > "${OUTPUT_DIR}/report.html"
fi

echo "Amass enumeration completed. Results saved to ${OUTPUT_DIR}/"
