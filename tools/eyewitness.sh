#!/usr/bin/env bash
# AMODA Tool Wrapper: EyeWitness
# Usage: ./tools/eyewitness.sh <input_file> <output_dir> [options]
# Website screenshot and information gathering tool

set -euo pipefail
IFS=$'\n\t'

if [ "$#" -lt 2 ]; then
    echo "Usage: $0 <input_file> <output_dir> [options]"
    echo "Input file should contain URLs, one per line"
    echo "Example: $0 urls.txt output/eyewitness --threads 10 --headless"
    exit 1
fi

INPUT_FILE="$1"
OUTPUT_DIR="$2"
shift 2

# Check if input file exists
if [ ! -f "${INPUT_FILE}" ]; then
    echo "Error: Input file not found: ${INPUT_FILE}" >&2
    exit 1
fi

# Create output directory if it doesn't exist
mkdir -p "${OUTPUT_DIR}"

# Build the EyeWitness command
EYE_CMD=("python3" "$(which eyewitness.py 2>/dev/null || echo "eyewitness.py")")

# Add common options
EYE_CMD+=(
    "-f" "${INPUT_FILE}"
    "-d" "${OUTPUT_DIR}"
    "--no-prompt"
    "--threads" "10"
    "--timeout" "15"
    "--user-agent" "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36"
    "--prepend-https"
    "--no-ocr"
    "--no-dns"
)

# Add any additional options
EYE_CMD+=("$@")

# Execute the command
echo "Starting EyeWitness scan..."
"${EYE_CMD[@]}" 2>&1 | tee "${OUTPUT_DIR}/eyewitness.log"

echo "EyeWitness scan completed. Results saved to ${OUTPUT_DIR}/"
