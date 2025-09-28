#!/usr/bin/env bash
# AMODA Enhanced Dorking Tool
# Supports Google, GitHub, and general dorking

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Default values
TARGET=""
OUTPUT_DIR="./output/dorking"
LOG_FILE="${OUTPUT_DIR}/dorking_$(date +%Y%m%d_%H%M%S).log"
DORK_TYPE="google"  # Default to Google dorks

# Create output directory
mkdir -p "$OUTPUT_DIR"

# Function to display help
show_help() {
    echo -e "${BLUE}AMODA Enhanced Dorking Tool${NC}"
    echo "Usage: $0 -t <target> [-d <dork_type>] [-o <output_dir>]"
    echo "  -t  Target domain or organization name (required)"
    echo "  -d  Dork type: google, github, or all (default: google)"
    echo "  -o  Output directory (default: ./output/dorking)"
    echo -e "\nExamples:"
    echo "  $0 -t example.com -d google"
    echo "  $0 -t githubuser -d github"
    echo "  $0 -t example.org -d all -o ./custom_output"
    exit 0
}

# Parse command line arguments
while getopts "t:d:o:h" opt; do
    case $opt in
        t) TARGET="$OPTARG" ;;
        d) DORK_TYPE="$OPTARG" ;;
        o) OUTPUT_DIR="$OPTARG" ;;
        h) show_help ;;
        *) echo -e "${RED}[!] Invalid option: -$OPTARG${NC}" >&2; exit 1 ;;
    esac
done

# Validate target
if [ -z "$TARGET" ]; then
    echo -e "${RED}[!] Error: Target (-t) is required${NC}" >&2
    show_help
    exit 1
fi

# Function to log messages
log() {
    local message="[$(date +'%Y-%m-%d %H:%M:%S')] $1"
    echo -e "$message" | tee -a "$LOG_FILE"
}

# Function to run Google dorks
google_dork() {
    local target=$1
    local output_file="${OUTPUT_DIR}/google_dorks_${target//[^a-zA-Z0-9]/_}.txt"
    
    log "${BLUE}[*] Running Google dorks for: $target${NC}"
    
    # Common Google dorks
    local dorks=(
        "site:$target filetype:pdf | filetype:doc | filetype:docx | filetype:xls | filetype:xlsx | filetype:ppt | filetype:pptx"
        "site:$target inurl:admin | inurl:login | inurl:wp-admin | inurl:administrator"
        "site:$target intitle:\"index of\" | intitle:\"parent directory\""
        "site:$target ext:env | ext:env.example | ext:env.local | ext:env.development"
        "site:$target intext:\"password\" | intext:\"username\" | intext:\"api_key\" | intext:\"api key\" | intext:\"secret\""
        "site:$target intext:\"api key\" | intext:\"api_key\" | intext:\"apikey\" | intext:\"api-key\""
        "site:$target intext:\"private key\" | intext:\"ssh-rsa\" | intext:\"ssh-dss\" | intext:\"ecdsa-sha2\" | intext:\"ssh-ed25519\""
        "site:$target intext:\"-----BEGIN RSA PRIVATE KEY-----\" | \"-----BEGIN DSA PRIVATE KEY-----\" | \"-----BEGIN EC PRIVATE KEY-----\""
        "site:$target ext:log | ext:txt | ext:conf | ext:cnf | ext:ini | ext:cfg | ext:config"
        "site:$target intext:\"sql syntax\" | intext:\"syntax error in your SQL\" | intext:\"unclosed quotation mark\""
    )
    
    # Execute dorks
    for dork in "${dorks[@]}"; do
        log "${YELLOW}[+] Searching: $dork${NC}"
        echo "$dork" >> "$output_file"
        # Note: For actual search, you would typically use a tool like goop or a browser automation
        # For now, we'll just log the dorks
        echo "    [Results would appear here]" | tee -a "$output_file"
        echo "" >> "$output_file"
        sleep 1  # Be nice to Google
    done
    
    log "${GREEN}[+] Google dorking completed. Results saved to: $output_file${NC}"
}

# Function to run GitHub dorks
github_dork() {
    local target=$1
    local output_file="${OUTPUT_DIR}/github_dorks_${target//[^a-zA-Z0-9]/_}.txt"
    
    log "${BLUE}[*] Running GitHub dorks for: $target${NC}"
    
    # Common GitHub dorks
    local dorks=(
        "$target password"
        "$target api_key"
        "$target secret"
        "$target token"
        "$target key"
        "$target credential"
        "$target .env"
        "$target .git-credentials"
        "$target .npmrc"
        "$target .pypirc"
        "$target .dockercfg"
        "$target .npmrc _auth"
        "$target s3.amazonaws.com"
        "$target .aws/credentials"
        "$target .pgpass"
        "$target .rds_config"
        "$target database.yml"
        "$target config.php"
        "$target config.json"
        "$target config.yml"
    )
    
    # Execute dorks
    for dork in "${dorks[@]}"; do
        log "${YELLOW}[+] Searching: $dork${NC}"
        echo "$dork" >> "$output_file"
        # Note: For actual search, you would use GitHub's API or a tool like gitrob
        # For now, we'll just log the dorks
        echo "    [Results would appear here]" | tee -a "$output_file"
        echo "" >> "$output_file"
        sleep 1  # Be nice to GitHub
    done
    
    log "${GREEN}[+] GitHub dorking completed. Results saved to: $output_file${NC}"
}

# Function to run all dork types
run_all_dorks() {
    log "${BLUE}[*] Running all dork types for: $TARGET${NC}"
    google_dork "$TARGET"
    github_dork "$TARGET"
}

# Main execution
log "${BLUE}[*] Starting AMODA Enhanced Dorking Tool${NC}"
log "Target: $TARGET"
log "Dork Type: $DORK_TYPE"
log "Output Directory: $OUTPUT_DIR"

case $DORK_TYPE in
    google)
        google_dork "$TARGET"
        ;;
    github)
        github_dork "$TARGET"
        ;;
    all)
        run_all_dorks
        ;;
    *)
        log "${RED}[!] Invalid dork type: $DORK_TYPE${NC}"
        show_help
        exit 1
        ;;
esac

log "${GREEN}[+] Dorking completed. Check the output files in: $OUTPUT_DIR${NC}"
