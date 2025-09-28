#!/usr/bin/env bash
# AMODA Tool Wrapper: Nuclei Templates
# Usage: ./tools/nuclei_templates.sh [options]
# Manage and update Nuclei templates for vulnerability scanning

set -euo pipefail
IFS=$'\n\t'

# Get the project root directory
PROJECT_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TEMPLATE_DIR="${PROJECT_ROOT}/templates"

# Build the nuclei command with template directory
NUCLEI_CMD=("nuclei" "-t" "${TEMPLATE_DIR}")

# Add any additional options
NUCLEI_CMD+=("$@")

# Function to update templates
update_templates() {
    echo "Updating Nuclei templates in ${TEMPLATE_DIR}..."
    
    # Create templates directory if it doesn't exist
    mkdir -p "${TEMPLATE_DIR}"
    
    # Update templates using nuclei
    nuclei -update-templates -t "${TEMPLATE_DIR}" 2>&1 | tee "${TEMPLATE_DIR}/update.log"
    
    # Verify templates were updated
    if [ -d "${TEMPLATE_DIR}" ] && [ -n "$(ls -A "${TEMPLATE_DIR}" 2>/dev/null)" ]; then
        echo "Templates updated successfully in ${TEMPLATE_DIR}"
        echo "Total templates: $(find "${TEMPLATE_DIR}" -type f -name "*.yaml" | wc -l)"
    else
        echo "Warning: Failed to update templates. Using existing templates if available."
    fi
}

# Check if templates exist, if not, update them
if [ ! -d "${TEMPLATE_DIR}" ] || [ -z "$(ls -A "${TEMPLATE_DIR}" 2>/dev/null)" ]; then
    update_templates
fi

# If --update is in the options, update templates
for arg in "$@"; do
    if [ "${arg}" = "--update" ] || [ "${arg}" = "-u" ]; then
        update_templates
        break
    fi
done

echo "Nuclei templates are ready in ${TEMPLATE_DIR}"
echo "Use them with: nuclei -t ${TEMPLATE_DIR} [other options]"
echo "Example: nuclei -t ${TEMPLATE_DIR} -u https://example.com"
