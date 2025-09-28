#!/usr/bin/env bash
# AMODA Tool: Dorking Tool
# Searches for sensitive information using Google and GitHub dorks
# Usage: ./tools/dorking_tool.sh -t <target> -o <output_dir> [options]

set -euo pipefail
IFS=$'\n\t'

# ----------------------------
# Defaults and Configuration
# ----------------------------
TARGET=""
OUTPUT_DIR=""
AGGRESSIVE=0
VERBOSE=0
MAX_RESULTS=50
USER_AGENT="Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36"
GOOGLE_DELAY=5  # Delay between Google requests to avoid rate limiting
GITHUB_TOKEN=""  # Optional GitHub token for higher rate limits

# Sensitive patterns to look for
declare -A SENSITIVE_PATTERNS=(
    ["api[_-]?key"]="API Key"
    ["[a-zA-Z0-9_\-\.]+@[a-zA-Z0-9_\-\.]+\.[a-zA-Z]{2,5}"]="Email Address"
    ["(?:4[0-9]{12}(?:[0-9]{3})?|5[1-5][0-9]{14}|3[47][0-9]{13}|3(?:0[0-5]|[68][0-9])[0-9]{11}|6(?:011|5[0-9]{2})[0-9]{12}|(?:2131|1800|35\d{3})\d{11})"]="Credit Card Number"
    ["[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}"]="UUID"
    ["(?i)password\s*[=:][\s\'"]*[^\s\'\"]+"]="Password"
    ["(?i)secret[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Secret"
    ["(?i)token[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Token"
    ["(?i)credential[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Credential"
    ["(?i)passwd[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Password"
    ["(?i)pwd[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Password"
    ["(?i)private[\s\'"]*key[\s\'"]*[=:][\s\'"]*[^\s\'\"]+"]="Private Key"
    ["-----BEGIN (RSA|DSA|EC|PGP|OPENSSH) PRIVATE KEY-----"]="Private Key Block"
    ["xox[ab]-[0-9a-zA-Z\-]+"]="Slack Token"
    ["https://hooks.slack.com/services/[A-Za-z0-9]+/[A-Za-z0-9]+/[a-zA-Z0-9]+"]="Slack Webhook"
    ["AIza[0-9A-Za-z\\-_]+"]="Google API Key"
    ["ya29\\.[0-9A-Za-z\\-_]+"]="Google OAuth Token"
    ["6L[0-9A-Za-z-_]{38}|6[0-9a-zA-Z_-]{39}"]="reCAPTCHA Key"
    ["access_token=[0-9a-f]{32}"]="Access Token"
    ["AKIA[0-9A-Z]{16}"]="AWS Access Key ID"
    ["[0-9a-zA-Z/+]{40}"]="AWS Secret Key"
    ["[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}"]="UUID"
)

# Common file extensions for sensitive files
declare -a SENSITIVE_EXTENSIONS=(
    "sql" "sql.gz" "sql.zip" "sql.tar.gz" "sql.backup"
    "dump" "backup" "bak" "db" "db.gz" "db.zip"
    "pem" "key" "ppk" "p12" "pfx" "crt" "csr"
    "env" "env.example" "env.local" "env.development" "env.production"
    "config.php" "database.php" "settings.php" "wp-config.php"
    "id_rsa" "id_dsa" "id_ecdsa" "id_ed25519"
    "htpasswd" "htaccess" "git-credentials" "npmrc" "dockercfg"
)

# ----------------------------
# Helper Functions
# ----------------------------
log() {
    local level="$1"
    local message="$2"
    local timestamp=$(date '+%Y-%m-%d %H:%M:%S')
    
    case "$level" in
        "INFO") echo -e "[${timestamp}] [INFO] ${message}" ;;
        "WARN") echo -e "\033[33m[${timestamp}] [WARN] ${message}\033[0m" >&2 ;;
        "ERROR") echo -e "\033[31m[${timestamp}] [ERROR] ${message}\033[0m" >&2 ;;
        "SUCCESS") echo -e "\033[32m[${timestamp}] [SUCCESS] ${message}\033[0m" ;;
        *) echo -e "[${timestamp}] [${level}] ${message}" ;;
    esac
}

check_dependencies() {
    local missing=()
    
    for cmd in curl jq git rg; do
        if ! command -v "$cmd" &> /dev/null; then
            missing+=("$cmd")
        fi
    done
    
    if [ ${#missing[@]} -gt 0 ]; then
        log "ERROR" "Missing required dependencies: ${missing[*]}"
        log "INFO" "Install them using your package manager, e.g., 'sudo apt install ${missing[*]}'"
        exit 1
    fi
}

# Function to sanitize filenames
sanitize_filename() {
    local filename="$1"
    echo "$filename" | tr -cd '[:alnum:]._-' | tr '[:upper:]' '[:lower:]' | sed 's/^[^a-z0-9]*//;s/[^a-z0-9]*$//'
}

# Function to extract domain from URL
extract_domain() {
    echo "$1" | awk -F/ '{print $3}'
}

# Function to check if URL is valid
is_valid_url() {
    [[ "$1" =~ ^https?://[^/]+ ]] && return 0 || return 1
}

# Function to make HTTP requests with retries
http_request() {
    local url="$1"
    local max_retries=3
    local retry_delay=2
    local attempt=0
    local response
    
    while [ $attempt -lt $max_retries ]; do
        response=$(curl -s -A "$USER_AGENT" -w "%{http_code}" -o /dev/null "$url" 2>/dev/null)
        local status=$?
        
        if [ $status -eq 0 ] && [ "$response" -lt 500 ]; then
            curl -s -A "$USER_AGENT" "$url"
            return 0
        fi
        
        attempt=$((attempt + 1))
        log "WARN" "Request failed (attempt $attempt/$max_retries). Retrying in ${retry_delay}s..."
        sleep $retry_delay
    done
    
    log "ERROR" "Failed to fetch $url after $max_retries attempts"
    return 1
}

# Function to check if a URL is accessible
check_url_accessible() {
    local url="$1"
    local status_code
    
    status_code=$(curl -s -o /dev/null -w "%{http_code}" -A "$USER_AGENT" "$url" 2>/dev/null)
    
    if [ "$status_code" -ge 200 ] && [ "$status_code" -lt 400 ]; then
        return 0
    else
        return 1
    fi
}

# ----------------------------
# Dorking Functions
# ----------------------------
# Function to generate Google dorks for a target
generate_google_dorks() {
    local target="$1"
    local domain=$(extract_domain "$target")
    
    # Basic dorks
    echo "site:$domain inurl:admin"
    echo "site:$domain inurl:login"
    echo "site:$domain inurl:config"
    echo "site:$domain inurl:backup"
    echo "site:$domain inurl:backup -site:github.com"
    echo "site:$domain ext:sql | ext:sql.gz | ext:sql.zip | ext:sql.tar.gz"
    echo "site:$domain ext:env | ext:env.example | ext:env.local"
    echo "site:$domain ext:log | ext:txt | ext:conf | ext:cnf | ext:ini | ext:cfg | ext:config"
    echo "site:$domain "index of" "parent directory""
    echo "site:$domain "api key" | "api_key" | "api-key" | "apikey""
    echo "site:$domain "password" | "passwd" | "pwd" | "secret" | "token""
    echo "site:$domain "private key" | "ssh-rsa" | "ssh-dss" | "ecdsa-sha2" | "ssh-ed25519""
    echo "site:$domain "-----BEGIN RSA PRIVATE KEY-----" | "-----BEGIN DSA PRIVATE KEY-----" | "-----BEGIN EC PRIVATE KEY-----""
    
    # Check for common admin paths
    for path in admin/ login/ wp-admin/ administrator/ phpmyadmin/ dbadmin/ mysql/ sql/ backup/; do
        echo "site:$domain inurl:$path"
    done
    
    # Check for common configuration files
    for file in .env config.php database.php settings.php wp-config.php; do
        echo "site:$domain inurl:$file"
    done
    
    # Check for common backup files
    for ext in "${SENSITIVE_EXTENSIONS[@]}"; do
        echo "site:$domain ext:$ext"
    done
}

# Function to search Google with dorks
google_dork_search() {
    local query="$1"
    local output_file="$2"
    local results=()
    local start=0
    local max_results=$MAX_RESULTS
    local count=0
    
    log "INFO" "Searching Google for: $query"
    
    while [ $count -lt $max_results ]; do
        local url="https://www.google.com/search?q=${query}&start=${start}&num=10"
        
        log "DEBUG" "Fetching results from: $url"
        
        # Make the request and extract URLs
        local html=$(http_request "$url")
        
        if [ -z "$html" ]; then
            log "WARN" "No response from Google. Rate limited?"
            break
        fi
        
        # Extract URLs from search results
        local urls=$(echo "$html" | grep -oP 'href="/url\?q=\K[^&]+(?=&)' | sed 's/%3Fv%3D/\?v=/;s/%3D/=/g;s/%3A/:/g;s/%3F/?/g;s/%3D/=/g')
        
        # Check if we got any results
        if [ -z "$urls" ]; then
            log "INFO" "No more results found"
            break
        fi
        
        # Process each URL
        while IFS= read -r url; do
            # Skip Google URLs and other non-result links
            if [[ "$url" == *"google."* ]] || [[ "$url" == *"webcache.google"* ]]; then
                continue
            fi
            
            # Skip duplicate URLs
            if ! printf '%s\n' "${results[@]}" | grep -q "^${url}$"; then
                results+=("$url")
                echo "$url" >> "$output_file"
                count=$((count + 1))
                
                if [ $count -ge $max_results ]; then
                    break
                fi
            fi
        done <<< "$urls"
        
        # Move to the next page of results
        start=$((start + 10))
        
        # Be nice to Google
        sleep $GOOGLE_DELAY
    done
    
    log "SUCCESS" "Found ${#results[@]} results for query: $query"
}

# Function to search GitHub for sensitive information
github_dork_search() {
    local target="$1"
    local output_file="$2"
    local domain=$(extract_domain "$target")
    local results=0
    
    # Check if GitHub token is provided for authenticated requests
    local auth_header=()
    if [ -n "$GITHUB_TOKEN" ]; then
        auth_header=(-H "Authorization: token $GITHUB_TOKEN")
        log "INFO" "Using GitHub token for authenticated requests"
    else
        log "WARN" "No GitHub token provided. Rate limits will apply (60 requests/hour)"
    fi
    
    # Common GitHub dorks
    local dorks=(
        "$domain password"
        "$domain api_key"
        "$domain secret"
        "$domain token"
        "$domain credential"
        "$domain .env"
        "$domain config"
        "$domain private key"
        "$domain .pem"
        "$domain .ppk"
        "$domain id_rsa"
        "$domain id_dsa"
        "$domain .git-credentials"
        "$domain .npmrc"
        "$domain .dockercfg"
        "$domain .aws/credentials"
        "$domain .s3cfg"
        "$domain .netrc"
        "$domain .pgpass"
        "$domain .gitconfig"
        "$domain .htpasswd"
        "$domain .env.example"
        "$domain wp-config.php"
        "$domain database.yml"
        "$domain settings.py"
        "$domain config.json"
    )
    
    log "INFO" "Searching GitHub for sensitive information related to: $domain"
    
    # Create a temporary file for GitHub results
    local github_results="${output_file}.github"
    > "$github_results"
    
    # Search for each dork
    for dork in "${dorks[@]}"; do
        local encoded_dork=$(echo "$dork" | jq -sRr @uri)
        local api_url="https://api.github.com/search/code?q=${encoded_dork}&per_page=10"
        
        log "DEBUG" "Searching GitHub for: $dork"
        
        # Make the API request
        local response=$(curl -s -A "$USER_AGENT" "${auth_header[@]}" "$api_url")
        
        # Check rate limit
        local remaining=$(curl -s -I -A "$USER_AGENT" "${auth_header[@]}" "https://api.github.com/rate_limit" | grep -i 'x-ratelimit-remaining:' | awk '{print $2}' | tr -d '\r')
        log "DEBUG" "GitHub API requests remaining: $remaining"
        
        # Parse the response
        local items=$(echo "$response" | jq -r '.items[] | .html_url' 2>/dev/null)
        
        if [ -n "$items" ] && [ "$items" != "null" ]; then
            echo "$items" >> "$github_results"
            results=$((results + $(echo "$items" | wc -l)))
        fi
        
        # Be nice to GitHub
        sleep 2
    done
    
    # Remove duplicates and append to output file
    if [ -s "$github_results" ]; then
        sort -u "$github_results" >> "$output_file"
        log "SUCCESS" "Found $results unique GitHub results for $domain"
    else
        log "INFO" "No sensitive information found on GitHub for $domain"
    fi
    
    # Clean up
    rm -f "$github_results"
}

# Function to scan URLs for sensitive information
scan_for_sensitive_info() {
    local input_file="$1"
    local output_file="$2"
    local count=0
    
    log "INFO" "Scanning URLs for sensitive information..."
    
    # Create a temporary file for the results
    local temp_file=$(mktemp)
    
    # Process each URL
    while IFS= read -r url; do
        # Skip empty lines
        if [ -z "$url" ]; then
            continue
        fi
        
        log "DEBUG" "Scanning URL: $url"
        
        # Get the content of the URL
        local content=$(http_request "$url")
        
        if [ -z "$content" ]; then
            log "WARN" "Failed to fetch content from: $url"
            continue
        fi
        
        # Check for sensitive patterns
        local found_sensitive=0
        
        for pattern in "${!SENSITIVE_PATTERNS[@]}"; do
            local pattern_name="${SENSITIVE_PATTERNS[$pattern]}"
            
            # Use ripgrep for pattern matching
            if echo "$content" | rg -i "$pattern" >/dev/null; then
                log "SUCCESS" "Found $pattern_name in: $url"
                echo "$url" >> "$temp_file"
                found_sensitive=1
                count=$((count + 1))
                break
            fi
        done
        
        # If no sensitive patterns found, check for sensitive file extensions
        if [ $found_sensitive -eq 0 ]; then
            for ext in "${SENSITIVE_EXTENSIONS[@]}"; do
                if [[ "$url" =~ \.${ext}(\?|\#|$) ]]; then
                    log "SUCCESS" "Found sensitive file with extension .$ext: $url"
                    echo "$url" >> "$temp_file"
                    count=$((count + 1))
                    break
                fi
            done
        fi
        
        # Be nice to the server
        sleep 1
        
    done < "$input_file"
    
    # Remove duplicates and save to output file
    if [ -s "$temp_file" ]; then
        sort -u "$temp_file" > "$output_file"
        log "SUCCESS" "Found $count unique URLs with sensitive information"
    else
        log "INFO" "No sensitive information found in the scanned URLs"
        > "$output_file"
    fi
    
    # Clean up
    rm -f "$temp_file"
}

# ----------------------------
# Main Function
# ----------------------------
main() {
    # Parse command line arguments
    while getopts "t:o:m:avh" opt; do
        case "$opt" in
            t) TARGET="$OPTARG" ;;
            o) OUTPUT_DIR="$OPTARG" ;;
            m) MAX_RESULTS="$OPTARG" ;;
            a) AGGRESSIVE=1 ;;
            v) VERBOSE=1 ;;
            h) show_help ; exit 0 ;;
            *) show_help ; exit 1 ;;
        esac
    done
    
    # Check if target is provided
    if [ -z "$TARGET" ]; then
        log "ERROR" "Target (-t) is required"
        show_help
        exit 1
    fi
    
    # Check if output directory is provided
    if [ -z "$OUTPUT_DIR" ]; then
        OUTPUT_DIR="./dorking_results"
        log "INFO" "No output directory specified. Using default: $OUTPUT_DIR"
    fi
    
    # Create output directory if it doesn't exist
    mkdir -p "$OUTPUT_DIR"
    
    # Generate a timestamp for this run
    local timestamp=$(date +"%Y%m%d_%H%M%S")
    
    # Set up log file
    local log_file="${OUTPUT_DIR}/dorking_${timestamp}.log"
    exec > >(tee -a "$log_file") 2>&1
    
    log "INFO" "Starting dorking tool at $(date)"
    log "INFO" "Target: $TARGET"
    log "INFO" "Output directory: $OUTPUT_DIR"
    
    # Check dependencies
    check_dependencies
    
    # Create a temporary file for storing all URLs
    local all_urls_file="${OUTPUT_DIR}/all_urls_${timestamp}.txt"
    > "$all_urls_file"
    
    # Generate Google dorks and search
    log "INFO" "Generating Google dorks..."
    local google_dorks_file="${OUTPUT_DIR}/google_dorks_${timestamp}.txt"
    generate_google_dorks "$TARGET" > "$google_dorks_file"
    
    # Search Google with each dork
    log "INFO" "Searching Google with generated dorks..."
    local google_results_file="${OUTPUT_DIR}/google_results_${timestamp}.txt"
    > "$google_results_file"
    
    while IFS= read -r dork; do
        if [ -n "$dork" ]; then
            google_dork_search "$dork" "$google_results_file"
        fi
    done < "$google_dorks_file"
    
    # Append Google results to all URLs
    if [ -s "$google_results_file" ]; then
        cat "$google_results_file" >> "$all_urls_file"n        log "INFO" "Found $(wc -l < "$google_results_file") unique URLs from Google"
    else
        log "WARN" "No results found from Google"
    fi
    
    # Search GitHub for sensitive information
    log "INFO" "Searching GitHub for sensitive information..."
    local github_results_file="${OUTPUT_DIR}/github_results_${timestamp}.txt"
    > "$github_results_file"
    
    github_dork_search "$TARGET" "$github_results_file"
    
    # Append GitHub results to all URLs
    if [ -s "$github_results_file" ]; then
        cat "$github_results_file" >> "$all_urls_file"
        log "INFO" "Found $(wc -l < "$github_results_file") unique URLs from GitHub"
    else
        log "WARN" "No results found from GitHub"
    fi
    
    # Remove duplicate URLs
    sort -u "$all_urls_file" > "${all_urls_file}.tmp"
    mv "${all_urls_file}.tmp" "$all_urls_file"
    
    log "INFO" "Found $(wc -l < "$all_urls_file") unique URLs in total"
    
    # Scan URLs for sensitive information
    local sensitive_urls_file="${OUTPUT_DIR}/sensitive_urls_${timestamp}.txt"
    scan_for_sensitive_info "$all_urls_file" "$sensitive_urls_file"
    
    # Generate a summary report
    generate_report "$TARGET" "$OUTPUT_DIR" "$timestamp" "$all_urls_file" "$sensitive_urls_file"
    
    log "SUCCESS" "Dorking completed successfully!"
    log "INFO" "Results saved to: $OUTPUT_DIR"
    log "INFO" "Log file: $log_file"
}

# Function to generate a summary report
generate_report() {
    local target="$1"
    local output_dir="$2"
    local timestamp="$3"
    local all_urls_file="$4"
    local sensitive_urls_file="$5"
    
    local report_file="${output_dir}/dorking_report_${timestamp}.md"
    
    {
        echo "# Dorking Tool Report"
        echo "## Target: $target"
        echo "## Date: $(date)"
        echo ""
        
        # Summary
        echo "## Summary"
        echo "- **Total URLs Found**: $(wc -l < "$all_urls_file")"
        echo "- **Sensitive URLs Found**: $(wc -l < "$sensitive_urls_file")"
        echo ""
        
        # Sensitive URLs
        if [ -s "$sensitive_urls_file" ]; then
            echo "## Sensitive URLs Found"
            echo ""
            echo "| URL | Type |"
            echo "|-----|------|"
            
            while IFS= read -r url; do
                local type="Unknown"
                
                # Determine the type of sensitive information
                for pattern in "${!SENSITIVE_PATTERNS[@]}"; do
                    if [[ "$url" =~ $pattern ]]; then
                        type="${SENSITIVE_PATTERNS[$pattern]}"
                        break
                    fi
                done
                
                # If no pattern matched, check file extension
                if [ "$type" = "Unknown" ]; then
                    for ext in "${SENSITIVE_EXTENSIONS[@]}"; do
                        if [[ "$url" =~ \.${ext}(\?|\#|$) ]]; then
                            type="Sensitive File (.$ext)"
                            break
                        fi
                    done
                fi
                
                echo "| $url | $type |"
            done < "$sensitive_urls_file"
            
            echo ""
        fi
        
        # All URLs
        echo "## All URLs Found"
        echo ""
        echo "$(wc -l < "$all_urls_file") URLs found in total."
        echo ""
        
        # Google Dorks Used
        if [ -s "${output_dir}/google_dorks_${timestamp}.txt" ]; then
            echo "## Google Dorks Used"
            echo ""
            echo '```'
            cat "${output_dir}/google_dorks_${timestamp}.txt"
            echo '```'
            echo ""
        fi
        
        # Conclusion
        echo "## Conclusion"
        echo ""
        echo "This report was generated by the AMODA Dorking Tool."
        echo "Review the sensitive URLs and take appropriate action to secure any exposed information."
        
    } > "$report_file"
    
    log "INFO" "Report generated: $report_file"
}

# Function to show help
show_help() {
    cat << EOF
AMODA Dorking Tool - Find sensitive information using Google and GitHub dorks

Usage: $0 -t TARGET [options]

Options:
  -t TARGET       Target URL or domain to search for
  -o OUTPUT_DIR   Output directory for results (default: ./dorking_results)
  -m MAX_RESULTS  Maximum number of results to fetch (default: 50)
  -a              Aggressive mode (more thorough but slower)
  -v              Verbose output
  -h              Show this help message

Examples:
  # Basic usage
  $0 -t example.com -o ./results
  
  # Aggressive mode with more results
  $0 -t example.com -o ./results -m 100 -a
  
  # With GitHub token for authenticated requests
  GITHUB_TOKEN=your_token_here $0 -t example.com

Note: Be respectful of rate limits and terms of service for both Google and GitHub.
      Using this tool for unauthorized testing may violate their policies.
EOF
}

# Run the main function
main "$@"
