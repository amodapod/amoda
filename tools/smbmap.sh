#!/usr/bin/env bash
# AMODA Tool Wrapper: smbmap
# Usage: ./tools/smbmap.sh <target> <output_file> [username] [password] [domain]
# SMB enumeration tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <target> <output_file> [username] [password] [domain]"
    echo "Example: $0 192.168.1.100 output/smb_scan guest '' WORKGROUP"
    exit 1
fi

TARGET="$1"
OUTFILE="$2"
USERNAME="${3:-}"
PASSWORD="${4:-}"
DOMAIN="${5:-WORKGROUP}"

# Build the smbmap command
SMB_CMD=("smbmap" "-H" "${TARGET}")

# Add authentication if provided
if [ -n "${USERNAME}" ]; then
    SMB_CMD+=("-u" "${USERNAME}")
    
    if [ -n "${PASSWORD}" ]; then
        SMB_CMD+=("-p" "${PASSWORD}")
    else
        SMB_CMD+=("-p" "")
    fi
    
    SMB_CMD+=("-d" "${DOMAIN}")
else
    # Null session if no credentials provided
    SMB_CMD+=("-u" "''")
fi

# Add output options
SMB_CMD+=(
    "-q"
    "--no-write-check"
    "--no-banner"
)

# Run the command and capture output
{
    echo "SMB Share Enumeration for ${TARGET}"
    echo "================================"
    echo ""
    
    # 1. List shares
    echo "[+] Listing available shares:"
    "${SMB_CMD[@]}" 2>/dev/null || true
    
    # 2. Check for null session
    echo -e "\n[+] Checking for null session access:"
    smbmap -H "${TARGET}" -u "''" -p "" -d "${DOMAIN}" -q 2>/dev/null | grep -v "^\[" || true
    
    # 3. Check for common shares
    echo -e "\n[+] Checking common shares:"
    for share in ADMIN$ C$ IPC$; do
        echo -n "  - ${share}: "
        if "${SMB_CMD[@]}" --share "${share}" 2>&1 | grep -q "STATUS_ACCESS_DENIED"; then
            echo "Access Denied"
        elif "${SMB_CMD[@]}" --share "${share}" 2>&1 | grep -q "STATUS_BAD_NETWORK_NAME"; then
            echo "Not Found"
        else
            echo "Access Granted"
            # List files if access is granted
            echo "  Contents:"
            "${SMB_CMD[@]}" -r --share "${share}" 2>/dev/null | sed 's/^/    /' || true
        fi
    done
} | tee "${OUTFILE}.smbmap.txt"

echo "SMB enumeration completed. Results saved to ${OUTFILE}.smbmap.txt"
