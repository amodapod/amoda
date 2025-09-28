#!/usr/bin/env bash
# AMODA Tool Wrapper: Advanced Nmap Scanner
# Usage: ./tools/nmap_advanced.sh <target> <output_dir> [scan_type] [options]
# Comprehensive network scanning with Nmap

set -euo pipefail
IFS=$'\n\t'

# Check for root privileges
if [ "$EUID" -ne 0 ]; then
    echo "[!] Warning: Some Nmap scans require root privileges for detailed results"
    echo "    Consider running with sudo for full functionality"
fi

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_dir> [scan_type] [options]"
    echo ""
    echo "Scan Types:"
    echo "  quick       - Fast scan (top 1000 ports, no scripts)"
    echo "  full        - Comprehensive scan (all ports, version detection, scripts)"
    echo "  vuln        - Vulnerability assessment scan"
    echo "  discovery   - Network discovery only"
    echo "  web         - Web application focused scan"
    echo "  custom      - Custom scan (specify your own Nmap options)"
    echo ""
    echo "Examples:"
    echo "  $0 192.168.1.0/24 results/ quick"
    echo "  $0 example.com results/ full -T4"
    echo "  $0 10.0.0.1-100 results/ vuln"
    exit 1
fi

TARGET="$1"
OUTPUT_DIR="$2"
SCAN_TYPE="${3:-quick}"  # Default to quick scan
shift 3  # Remove the first 3 arguments, the rest are additional nmap options

# Create output directory with timestamp
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
SCAN_NAME="nmap_${SCAN_TYPE}_${TIMESTAMP}"
FULL_OUTPUT_DIR="${OUTPUT_DIR}/${SCAN_NAME}"
mkdir -p "${FULL_OUTPUT_DIR}"

# Common Nmap options
NMAP_OPTS=(
    "-v"
    "--open"
    "-oA" "${FULL_OUTPUT_DIR}/nmap_scan"
)

# Add scan type specific options
case "${SCAN_TYPE}" in
    quick)
        NMAP_OPTS+=(
            "-T4"
            "-F"  # Fast scan (100 most common ports)
            "--min-rate" "1000"
            "--max-retries" "1"
            "--host-timeout" "5m"
        )
        ;;
    full)
        NMAP_OPTS+=(
            "-p-"  # All ports
            "-sV"  # Version detection
            "-sC"  # Default scripts
            "-A"   # Aggressive scan
            "-T4"
            "--min-rate" "1000"
            "--version-intensity" "9"
            "--script-timeout" "30s"
            "--min-hostgroup" "64"
            "--min-parallelism" "10"
        )
        ;;
    vuln)
        NMAP_OPTS+=(
            "-sV"
            "-p-"
            "--script" "vuln"
            "-T4"
            "--script-args" "mincvss=5.0"
        )
        ;;
    discovery)
        NMAP_OPTS+=(
            "-sn"  # No port scan, just discovery
            "-PE"  # ICMP echo
            "-PS22-25,80,443,3389,8080"  # TCP SYN discovery on common ports
            "-PA22-25,80,443,3389,8080"  # TCP ACK discovery
            "-PU161"  # UDP discovery
            "-PY"     # SCTP INIT Ping
            "-T4"
        )
        ;;
    web)
        NMAP_OPTS+=(
            "-p" "80,443,8080,8443,8000,8008,8081,8090,8888,9080,9443"
            "-sV"
            "--script" "http-*,ssl-*"
            "-T4"
        )
        ;;
    custom)
        # Use whatever options were passed in
        NMAP_OPTS+=("$@")
        ;;
    *)
        echo "[!] Unknown scan type: ${SCAN_TYPE}"
        echo "    Using custom scan with provided options"
        NMAP_OPTS+=("$@")
        ;;
esac

# Add target and any additional options
NMAP_CMD=("nmap" "${NMAP_OPTS[@]}" "${TARGET}" "$@")

# Execute the scan
echo "[+] Starting Nmap ${SCAN_TYPE} scan against ${TARGET}"
echo "[+] Command: ${NMAP_CMD[*]}" | tee "${FULL_OUTPUT_DIR}/command.txt"
echo "[+] Output directory: ${FULL_OUTPUT_DIR}"

# Run Nmap
"${NMAP_CMD[@]}" 2>&1 | tee "${FULL_OUTPUT_DIR}/nmap_output.txt"

# Post-processing
if [ -f "${FULL_OUTPUT_DIR}/nmap_scan.xml" ]; then
    # Convert to HTML
    if command -v xsltproc &> /dev/null; then
        xsltproc "${FULL_OUTPUT_DIR}/nmap_scan.xml" -o "${FULL_OUTPUT_DIR}/nmap_scan.html"
    fi
    
    # Extract open ports
    grep -oP '[0-9]+/open' "${FULL_OUTPUT_DIR}/nmap_output.txt" | sort -n | uniq > "${FULL_OUTPUT_DIR}/open_ports.txt"
    
    # Generate a simple summary
    {
        echo "Nmap Scan Summary"
        echo "================="
        echo "Target: ${TARGET}"
        echo "Scan Type: ${SCAN_TYPE}"
        echo "Date: $(date)"
        echo ""
        echo "Open Ports:"
        cat "${FULL_OUTPUT_DIR}/open_ports.txt" || echo "No open ports found"
        echo ""
        echo "Scan Files:"
        find "${FULL_OUTPUT_DIR}" -type f -printf "- %f\n"
    } > "${FULL_OUTPUT_DIR}/summary.txt"
    
    echo "[+] Scan completed. Results saved to ${FULL_OUTPUT_DIR}"
    echo "    - HTML Report: ${FULL_OUTPUT_DIR}/nmap_scan.html"
    echo "    - Summary: ${FULL_OUTPUT_DIR}/summary.txt"
    echo "    - Raw Output: ${FULL_OUTPUT_DIR}/nmap_output.txt"
else
    echo "[!] Error: Scan may have failed. Check the output above for details." >&2
    exit 1
fi
