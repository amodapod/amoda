#!/usr/bin/env bash
# AMODA Tool Wrapper: RustScan
# Usage: ./tools/rustscan.sh <target> <output_file> [ports] [scan_type]
# Modern port scanner with advanced features

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [ports] [scan_type]"
    echo "Example: $0 192.168.1.0/24 output/rust_scan "1-65535" --top-ports 1000"
    echo "Note: Supports IP ranges, CIDR notation, and hostnames"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
PORTS="${3:---top-ports 1000}"  # Default to top 1000 ports
SCAN_TYPE="${4:--A}"  # Default to aggressive scan

# Create output directory if it doesn't exist
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Build the RustScan command
RUSTSCAN_CMD=("rustscan" "-a" "${TARGET}" "-r" "${PORTS}" "--" "${SCAN_TYPE}" "-sV" "-sC" "-oN" "${OUTFILE}.nmap" "-oX" "${OUTFILE}.xml")

# Execute the command
echo "Starting RustScan against ${TARGET}..."
"${RUSTSCAN_CMD[@]}" 2>&1 | tee "${OUTFILE}.rustscan.log"

# Convert XML to HTML if xsltproc is available
if command -v xsltproc &> /dev/null; then
    if [ -f "${OUTFILE}.xml" ]; then
        xsltproc -o "${OUTFILE}.html" /usr/share/nmap/nmap.xsl "${OUTFILE}.xml" 2>/dev/null || true
    fi
fi

echo "RustScan completed. Results saved to ${OUTFILE}.*"
