#!/usr/bin/env bash
# AMODA Tool Wrapper: sqlmap
# Usage: ./tools/sqlmap.sh <url> <output_file> [parameters]
# WARNING: This is a powerful SQL injection tool. Use with extreme caution and proper authorization.

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <url> <output_file> [sqlmap_options]"
    echo "WARNING: sqlmap is a powerful tool. Make sure you have proper authorization."
    exit 1
fi

URL="$1"
OUTFILE="$2"
shift 2

# Basic sqlmap scan with safety checks
echo "WARNING: sqlmap can be dangerous. Make sure you have proper authorization."
echo "Target URL: ${URL}"
echo "Output file: ${OUTFILE}.sqlmap"

# Run sqlmap with basic parameters
sqlmap -u "${URL}" \
    --batch \
    --output-dir="$(dirname "${OUTFILE}")" \
    --results-file="${OUTFILE}.sqlmap.txt" \
    "$@"

echo "SQLMap scan completed. Results saved to ${OUTFILE}.sqlmap*"
