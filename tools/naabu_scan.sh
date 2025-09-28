#!/usr/bin/env bash
# AMODA Tool Wrapper: Naabu Network Scanner
# Usage: ./tools/naabu_scan.sh <target> <output_file> [options]
# Fast and reliable port scanner with service detection

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [options]"
    echo "Example: $0 192.168.1.0/24 output/naabu_scan -p 1-65535 -sV"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
shift 2

# Check if running as root for SYN scan
if [[ " $* " =~ \ -sS\  ]] && [ "$(id -u)" -ne 0 ]; then
    echo "Warning: SYN scan (-sS) requires root privileges. Falling back to CONNECT scan."
    SCAN_TYPE="-sC"
else
    SCAN_TYPE="-sS"
fi

# Build the naabu command
NAABU_CMD=("naabu" "-host" "${TARGET}" "-o" "${OUTFILE}.txt" "-json" "${OUTFILE}.json")

# Add common options if not already specified
if ! [[ " $* " =~ \ -p\  ]]; then
    NAABU_CMD+=("-p" "80,443,8080,8443,22,21,25,110,143,993,995,3306,3389,5432,27017")
fi

# Add scan type if not specified
if ! [[ " $* " =~ \ -s[ACFS]\ ]]; then
    NAABU_CMD+=("${SCAN_TYPE}")
fi

# Add any additional options
NAABU_CMD+=("$@")

# Execute the command
echo "Starting Naabu scan for ${TARGET}..."
"${NAABU_CMD[@]}" 2>&1 | tee "${OUTFILE}.log"

# Process results
if [ -f "${OUTFILE}.json" ]; then
    # Count open ports
    OPEN_PORTS=$(jq '. | length' "${OUTFILE}.json" 2>/dev/null || echo "0")
    echo "Found ${OPEN_PORTS} open ports"
    
    # Generate a simple HTML report
    {
        echo "<html><head><title>Naabu Scan Report</title>"
        echo "<style>body{font-family: monospace; margin: 2em;}</style></head>"
        echo "<body><h1>Naabu Scan Report</h1>"
        echo "<p>Generated: $(date)</p>"
        echo "<p>Target: ${TARGET}</p>"
        echo "<p>Open Ports: ${OPEN_PORTS}</p>"
        
        if [ "${OPEN_POTS}" -gt 0 ]; then
            echo "<h2>Open Ports:</h2><pre>"
            jq -r '.[] | "\(.ip):\(.port) \(.service.name)//\(.service.version)"' "${OUTFILE}.json" 2>/dev/null
            echo "</pre>"
        fi
        
        echo "</body></html>"
    } > "${OUTFILE}.html"
fi

echo "Naabu scan completed. Results saved to ${OUTFILE%.*}.{txt,json,html}"
