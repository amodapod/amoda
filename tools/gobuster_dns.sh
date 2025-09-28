#!/usr/bin/env bash
# AMODA Tool Wrapper: Gobuster DNS
# Usage: ./tools/gobuster_dns.sh <domain> <wordlist> <output_file> [threads]
# DNS subdomain brute-forcing with Gobuster

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 3 ]; then
    echo "Usage: $0 <domain> <wordlist> <output_file> [threads]"
    echo "Example: $0 example.com /wordlists/subdomains.txt output/dns_scan 50"
    exit 1
fi

DOMAIN="$1"
WORDLIST="$2"
OUTFILE="$3"
THREADS="${4:-50}"

# Check if wordlist exists
if [ ! -f "${WORDLIST}" ]; then
    echo "Error: Wordlist not found: ${WORDLIST}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the gobuster command
GOBUSTER_CMD=("gobuster" "dns" "-d" "${DOMAIN}" "-w" "${WORDLIST}")

# Add common options
GOBUSTER_CMD+=(
    "-t" "${THREADS}"
    "-o" "${OUTFILE}.gobuster_dns.txt"
)

# Execute the command
echo "Starting Gobuster DNS scan for ${DOMAIN}..."
"${GOBUSTER_CMD[@]}" 2>&1 | tee "${OUTFILE}.gobuster_dns.log"

# Process results
if [ -f "${OUTFILE}.gobuster_dns.txt" ]; then
    # Count found subdomains
    FOUND_COUNT=$(grep -c "Found: " "${OUTFILE}.gobuster_dns.txt" || true)
    echo "Found ${FOUND_COUNT} subdomains"
    
    # Extract just the subdomains
    grep "Found: " "${OUTFILE}.gobuster_dns.txt" | awk '{print $2}' > "${OUTFILE}.subdomains.txt"
    
    # Generate a simple HTML report
    {
        echo "<html><body>"
        echo "<h1>Gobuster DNS Report for ${DOMAIN}</h1>"
        echo "<p>Scan completed: $(date)</p>"
        echo "<h2>Found Subdomains (${FOUND_COUNT}):</h2>"
        echo "<pre>"
        cat "${OUTFILE}.subdomains.txt"
        echo "</pre>"
        echo "</body></html>"
    } > "${OUTFILE}.gobuster_dns.html"
fi

echo "Gobuster DNS scan completed. Results saved to ${OUTPUT_DIR}/"
