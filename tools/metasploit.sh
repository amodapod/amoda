#!/usr/bin/env bash
# AMODA Tool Wrapper: Metasploit Framework
# Usage: ./tools/metasploit.sh <output_file> [resource_script]
# Penetration testing framework

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 1 ]; then
    echo "Usage: $0 <output_file> [resource_script]"
    echo "Example: $0 output/msf_scan scripts/scan.rc"
    echo "WARNING: This is a powerful exploitation framework. Use responsibly and legally."
    exit 1
fi

OUTFILE="$1"
RESOURCE_SCRIPT="${2:-}"

# Create output directory
OUTPUT_DIR="$(dirname "${OUTFILE}")"
mkdir -p "${OUTPUT_DIR}"

# Check if msfconsole is available
if ! command -v msfconsole &> /dev/null; then
    echo "Error: Metasploit Framework (msfconsole) not found." >&2
    echo "Please install it first: https://www.metasploit.com/"
    exit 1
fi

# Create a temporary resource file
TEMP_RC=$(mktemp)
echo "spool ${OUTFILE}.msf.log" > "${TEMP_RC}"
echo "setg LogLevel 3" >> "${TEMP_RC}"

# If a resource script is provided, use it
if [ -n "${RESOURCE_SCRIPT}" ] && [ -f "${RESOURCE_SCRIPT}" ]; then
    echo "Using resource script: ${RESOURCE_SCRIPT}"
    cat "${RESOURCE_SCRIPT}" >> "${TEMP_RC}"
else
    # Default commands if no resource script is provided
    echo "version" >> "${TEMP_RC}"
    echo "banner" >> "${TEMP_RC}"
    echo "help" >> "${TEMP_RC}"
    echo "exit" >> "${TEMP_RC}"
fi

# Execute Metasploit with the resource file
echo "Starting Metasploit Framework..."
msfconsole -q -r "${TEMP_RC}" 2>&1 | tee "${OUTFILE}.msf.txt"

# Clean up
rm -f "${TEMP_RC}"

echo "Metasploit session completed. Output saved to ${OUTFILE}.msf.*"
