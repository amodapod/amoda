#!/usr/bin/env bash
# amoda.sh — AMODA: Advanced Multi-Objective Detection & Analysis
# Intelligent security assessment framework with automated tool chaining
# Usage: ./amoda.sh -t target -o outdir [options]
#
# Features:
# - Intelligent tool chaining based on findings
# - Automated vulnerability verification
# - Context-aware scanning
# - Comprehensive reporting

set -euo pipefail
IFS=$'\n\t'
set -euo pipefail
IFS=$'\n\t'

# ----------------------------
# Defaults / Globals
# ----------------------------
TARGET=""
OUTDIR=""
THREADS=10
EXTRAS=0
AGGRESSIVE=0
SKIP_CONFIRM=0
NO_COLOR=0
UPLOAD=""
DISCORD=""
RUNID="$(date +%Y%m%d_%H%M%S)"

# ----------------------------
# Tool Registry
# ----------------------------
declare -A TOOL_REGISTRY=(
    # Discovery Tools
    [amass]="discovery,subdomains"
    [subfinder]="discovery,subdomains"
    [assetfinder]="discovery,subdomains"
    [findomain]="discovery,subdomains"
    [crt.sh]="discovery,subdomains,certificates"
    [certspotter]="discovery,subdomains,certificates"
    [gau]="discovery,urls,archives"
    [waybackurls]="discovery,urls,archives"
    [hakrawler]="discovery,urls,content"
    [gau_plus]="discovery,urls,archives,advanced"
    
    # Enumeration Tools
    [nmap]="enumeration,ports,services,network"
    [nmap_advanced]="enumeration,ports,services,network,advanced"
    [httpx]="enumeration,http,services"
    [whatweb]="enumeration,http,technologies"
    [wappalyzer]="enumeration,http,technologies"
    [nikto]="enumeration,http,vulnerabilities"
    [nikto_plus]="enumeration,http,vulnerabilities,advanced"
    
    # Content Discovery
    [ffuf]="content,discovery,fuzzing"
    [ffuf_advanced]="content,discovery,fuzzing,advanced"
    [gobuster]="content,discovery,directories"
    [feroxbuster]="content,discovery,directories,recursive"
    [dirb]="content,discovery,directories,wordlist"
    [wfuzz]="content,discovery,fuzzing,advanced"
    
    # Vulnerability Assessment
    [nuclei]="vulnerability,assessment,automated"
    [nuclei_templates]="vulnerability,assessment,templates"
    [sqlmap]="vulnerability,sql-injection,advanced"
    [sqlmap_api]="vulnerability,sql-injection,api,advanced"
    [dalfox]="vulnerability,xss,advanced"
    [wpscan]="vulnerability,wordpress,assessment"
    [wpscan_api]="vulnerability,wordpress,api,advanced"
    [sslyze]="vulnerability,ssl,assessment"
    [testssl]="vulnerability,ssl,assessment"
    [gitleaks]="vulnerability,secrets,git"
    [arjun]="vulnerability,parameters,discovery"
    [smbmap]="vulnerability,smb,enumeration"
    [commix]="vulnerability,command-injection,advanced"
    
    # Network Tools
    [masscan]="network,portscan,fast"
    [rustscan]="network,portscan,fast,advanced"
    [naabu]="network,portscan,advanced"
    [hydra]="network,bruteforce,credentials,advanced"
    [john]="password,cracking,offline,advanced"
    
    # OSINT
    [sherlock]="osint,username,enumeration"
    [spiderfoot]="osint,recon,automated"
    [theharvester]="osint,email,enumeration"
    [recon-ng]="osint,recon,framework,advanced"
    [metagoofil]="osint,metadata,documents"
)

# ----------------------------
# Results Database
# ----------------------------
RESULTS_DB="${OUTDIR}/amoda_results.db"
initialize_results_db() {
    sqlite3 "$RESULTS_DB" "
    CREATE TABLE IF NOT EXISTS findings (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tool TEXT NOT NULL,
        type TEXT NOT NULL,
        target TEXT NOT NULL,
        finding TEXT NOT NULL,
        severity TEXT,
        confidence REAL,
        raw_data TEXT,
        timestamp DATETIME DEFAULT CURRENT_TIMESTAMP
    );
    
    CREATE TABLE IF NOT EXISTS tool_runs (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        tool TEXT NOT NULL,
        status TEXT NOT NULL,
        start_time DATETIME,
        end_time DATETIME,
        output_file TEXT,
        findings_count INTEGER DEFAULT 0
    );
    "
}

log_finding() {
    local tool="$1"
    local type="$2"
    local target="$3"
    local finding="$4"
    local severity="${5:-info}"
    local confidence="${6:-0.0}"
    local raw_data="${7:-}"
    
    # Escape single quotes for SQL
    finding=${finding//\'/''}
    raw_data=${raw_data//\'/''}
    
    sqlite3 "$RESULTS_DB" "
    INSERT INTO findings (tool, type, target, finding, severity, confidence, raw_data)
    VALUES ('$tool', '$type', '$target', '$finding', '$severity', $confidence, '$raw_data');
    "
    # Update findings count for the tool run
    local run_id=$(sqlite3 "$RESULTS_DB" "SELECT id FROM tool_runs WHERE tool='$tool' ORDER BY id DESC LIMIT 1;")
    if [ -n "$run_id" ]; then
        sqlite3 "$RESULTS_DB" "
        UPDATE tool_runs 
        SET findings_count = findings_count + 1 
        WHERE id = $run_id;
        "
    fi
}

start_tool_run() {
    local tool="$1"
    sqlite3 "$RESULTS_DB" "
    INSERT INTO tool_runs (tool, status, start_time)
    VALUES ('$tool', 'running', datetime('now'));
    "
    # Return the run ID
    sqlite3 "$RESULTS_DB" "SELECT last_insert_rowid();"
}

end_tool_run() {
    local run_id="$1"
    local status="${2:-completed}"
    local output_file="${3:-}"
    
    sqlite3 "$RESULTS_DB" "
    UPDATE tool_runs 
    SET status = '$status',
        end_time = datetime('now'),
        output_file = '$output_file'
    WHERE id = $run_id;
    "
    # Update findings count if not already set
    local findings_count=$(sqlite3 "$RESULTS_DB" "
    SELECT COUNT(*) FROM findings 
    WHERE tool = (SELECT tool FROM tool_runs WHERE id = $run_id)
    AND timestamp >= (SELECT start_time FROM tool_runs WHERE id = $run_id);")
    
    sqlite3 "$RESULTS_DB" "
    UPDATE tool_runs 
    SET findings_count = $findings_count
    WHERE id = $run_id AND findings_count = 0;
    "
    echo "Tool run $run_id completed with status: $status (Findings: $findings_count)"
}

# ----------------------------
# Decision Engine
# ----------------------------
should_run_tool() {
    local tool="$1"
    local tool_type="${TOOL_REGISTRY[$tool]:-}"
    
    # If we don't know about this tool, don't run it
    [ -z "$tool_type" ] && return 1
    
    # Check if this is an advanced tool and we're not in aggressive mode
    if [[ "$tool_type" == *"advanced"* ]] && [ "$AGGRESSIVE" -ne 1 ]; then
        echo "Skipping advanced tool: $tool (use --aggressive to enable)"
        return 1
    fi
    
    # Check if this tool has already been run
    local last_run=$(sqlite3 "$RESULTS_DB" "
    SELECT status FROM tool_runs 
    WHERE tool = '$tool' 
    ORDER BY id DESC 
    LIMIT 1;")
    
    if [ "$last_run" = "completed" ]; then
        echo "Tool already completed: $tool"
        return 1
    fi
    
    # Check dependencies (e.g., don't run vulnerability scanners if no web services found)
    if [[ "$tool_type" == *"vulnerability"* ]]; then
        local web_services_count=$(sqlite3 "$RESULTS_DB" "
        SELECT COUNT(*) FROM findings 
        WHERE type IN ('http_service', 'https_service');")
        
        if [ "$web_services_count" -eq 0 ]; then
            echo "No web services found, skipping vulnerability tool: $tool"
            return 1
        fi
    fi
    
    return 0  # Tool should run
}

# Determine next tools to run based on findings
get_next_tools() {
    local next_tools=()
    
    # Check for web services
    local web_services_count=$(sqlite3 "$RESULTS_DB" "
    SELECT COUNT(*) FROM findings 
    WHERE type IN ('http_service', 'https_service');")
    
    # Check for specific technologies
    local wordpress_sites=$(sqlite3 "$RESULTS_DB" "
    SELECT COUNT(*) FROM findings 
    WHERE finding LIKE '%wordpress%' AND type = 'technology';")
    
    local joomla_sites=$(sqlite3 "$RESULTS_DB" "
    SELECT COUNT(*) FROM findings 
    WHERE finding LIKE '%joomla%' AND type = 'technology';")
    
    # Add tools based on findings
    if [ "$web_services_count" -gt 0 ]; then
        next_tools+=("nuclei" "nikto")
        
        if [ "$wordpress_sites" -gt 0 ]; then
            next_tools+=("wpscan")
        fi
        
        if [ "$AGGRESSIVE" -eq 1 ]; then
            next_tools+=("ffuf_advanced" "sqlmap" "dalfox")
        fi
    fi
    
    # Add discovery tools if we don't have many subdomains
    local subdomain_count=$(sqlite3 "$RESULTS_DB" "
    SELECT COUNT(DISTINCT target) FROM findings 
    WHERE type = 'subdomain';")
    
    if [ "$subdomain_count" -lt 10 ]; then
        next_tools+=("amass" "subfinder" "assetfinder")
    fi
    
    # Remove duplicates
    printf '%s\n' "${next_tools[@]}" | sort -u
}

# ----------------------------
# Reporting
# ----------------------------
generate_report() {
    local report_file="${OUTROOT}/amoda_report_${RUNID}.md"
    
    {
        echo "# AMODA Security Assessment Report"
        echo "Generated: $(date)"
        echo "Target: $TARGET"
        echo "Run ID: $RUNID"
        echo ""
        
        # Executive Summary
        echo "## Executive Summary"
        echo ""
        local total_findings=$(sqlite3 "$RESULTS_DB" "SELECT COUNT(*) FROM findings;")
        local high_risk=$(sqlite3 "$RESULTS_DB" "SELECT COUNT(*) FROM findings WHERE severity = 'high';")
        local medium_risk=$(sqlite3 "$RESULTS_DB" "SELECT COUNT(*) FROM findings WHERE severity = 'medium';")
        local low_risk=$(sqlite3 "$RESULTS_DB" "SELECT COUNT(*) FROM findings WHERE severity = 'low';")
        local info_risk=$(sqlite3 "$RESULTS_DB" "SELECT COUNT(*) FROM findings WHERE severity = 'info';")
        
        echo "- **Total Findings**: $total_findings"
        echo "- **High Risk**: $high_risk"
        echo "- **Medium Risk**: $medium_risk"
        echo "- **Low Risk**: $low_risk"
        echo "- **Informational**: $info_risk"
        echo ""
        
        # Tools Executed
        echo "## Tools Executed"
        echo ""
        echo "| Tool | Status | Findings |"
        echo "|------|--------|----------|"
        sqlite3 -list -separator ' | ' "$RESULTS_DB" \
            "SELECT tool, status, findings_count FROM tool_runs;" | \
            sed 's/^/| /; s/$/ |/'
        echo ""
        
        # Findings by Type
        echo "## Findings by Type"
        echo ""
        sqlite3 -list -separator ' | ' "$RESULTS_DB" \
            "SELECT type, COUNT(*) as count FROM findings GROUP BY type ORDER BY count DESC;" | \
            awk -F' \| ' '{print "- " $1 ": " $2}'
        echo ""
        
        # Detailed Findings
        echo "## Detailed Findings"
        echo ""
        sqlite3 -list -separator ' | ' "$RESULTS_DB" \
            "SELECT 
                datetime(timestamp) as time, 
                tool, 
                type, 
                severity, 
                target, 
                substr(finding, 1, 100) || '...' as finding_preview 
            FROM findings 
            ORDER BY 
                CASE severity 
                    WHEN 'critical' THEN 1 
                    WHEN 'high' THEN 2 
                    WHEN 'medium' THEN 3 
                    WHEN 'low' THEN 4 
                    ELSE 5 
                END,
                timestamp DESC;" | \
            awk -F' \| ' '{print "### " $2 " - " $3 " (" $4 ")" "\n" "- **Target**: " $5 "\n" "- **Time**: " $1 "\n" "- **Finding**: " $6 "\n"}'
        
        # Recommendations
        echo "## Recommendations"
        echo ""
        if [ "$high_risk" -gt 0 ]; then
            echo "### Critical/High Risk Findings"
            echo ""
            echo "- Address all critical and high-risk findings immediately as they may pose significant risk to your organization."
            echo "- Review the detailed findings and implement the recommended remediations."
            echo ""
        fi
        
        if [ "$medium_risk" -gt 0 ]; then
            echo "### Medium Risk Findings"
            echo ""
            echo "- Address medium risk findings in a timely manner to reduce potential attack surface."
            echo "- Prioritize based on business impact and exploitability."
            echo ""
        fi
        
        echo "### General Security Recommendations"
        echo ""
        echo "- Keep all systems and software up to date with the latest security patches."
        echo "- Implement a robust security monitoring and incident response program."
        echo "- Conduct regular security assessments and penetration tests."
        echo "- Provide security awareness training to all employees."
        echo "- Implement the principle of least privilege for all systems and services."
        echo ""
        
        # Appendix
        echo "## Appendix"
        echo ""
        echo "### Tool Versions"
        echo ""
        echo "The following tools were used in this assessment:"
        echo ""
        for tool in "${!TOOL_REGISTRY[@]}"; do
            if command -v "$tool" &> /dev/null; then
                echo "- $tool: $("$tool" --version 2>&1 | head -n 1)"
            fi
        done | sort
        
        echo ""
        echo "### About AMODA"
        echo ""
        echo "AMODA (Advanced Multi-Objective Detection & Analysis) is an open-source security assessment framework that automates security testing and vulnerability assessment."
        
    } > "$report_file"
    
    echo "Report generated: $report_file"
}

# ----------------------------
# Main Execution
# ----------------------------
main() {
    # Parse command line arguments
    while [[ $# -gt 0 ]]; do
        case "$1" in
            -t) TARGET="$2"; shift 2;;
            -o) OUTDIR="$2"; shift 2;;
            -T) THREADS="$2"; shift 2;;
            --extras) EXTRAS=1; shift;;
            --aggressive) AGGRESSIVE=1; shift;;
            --yes|-y) SKIP_CONFIRM=1; shift;;
            --no-color) NO_COLOR=1; shift;;
            --upload) UPLOAD="$2"; shift 2;;
            --discord) DISCORD="$2"; shift 2;;
            -h|--help) show_help; exit 0;;
            *) echo "Unknown option: $1"; show_help; exit 1;;
        esac
    done
    
    # Validate input
    if [ -z "$TARGET" ] || [ -z "$OUTDIR" ]; then
        echo "Error: -t target and -o outdir are required"
        show_help
        exit 1
    fi
    
    # Setup output directory
    mkdir -p "$OUTDIR"
    OUTROOT="${OUTDIR}/amoda_run_${RUNID}"
    mkdir -p "$OUTROOT"
    
    # Initialize database
    RESULTS_DB="${OUTROOT}/amoda_results.db"
    initialize_results_db
    
    # Show banner
    print_banner_terminal
    
    # Main scanning loop
    while true; do
        # Get next tools to run
        next_tools=($(get_next_tools))
        
        # If no more tools to run, exit
        if [ ${#next_tools[@]} -eq 0 ]; then
            echo "No more tools to run. Assessment complete."
            break
        fi
        
        # Run each tool
        for tool in "${next_tools[@]}"; do
            if should_run_tool "$tool"; then
                local run_id=$(start_tool_run "$tool")
                local output_file="${OUTROOT}/${tool}_${TARGET//\//_}.log"
                
                echo "Running tool: $tool (Run ID: $run_id)"
                
                # Run the tool with appropriate arguments
                case "$tool" in
                    amass|subfinder|assetfinder|findomain)
                        run_discovery_tool "$tool" "$TARGET" "$OUTROOT" "$output_file"
                        ;;
                    nmap|nmap_advanced)
                        run_nmap "$TARGET" "$OUTROOT" "$output_file"
                        ;;
                    nuclei|nuclei_templates)
                        run_nuclei "$TARGET" "$OUTROOT" "$output_file"
                        ;;
                    *)
                        # Default tool runner
                        run_generic_tool "$tool" "$TARGET" "$OUTROOT" "$output_file"
                        ;;
                esac
                
                # Parse tool output and log findings
                parse_tool_output "$tool" "$output_file"
                
                # Mark tool as completed
                end_tool_run "$run_id" "completed" "$output_file"
            fi
        done
    done
    
    # Generate final report
    generate_report
    
    echo "Assessment complete. Report saved to: ${OUTROOT}/amoda_report_${RUNID}.md"
}

# ----------------------------
# Tool Runners
# ----------------------------
run_discovery_tool() {
    local tool="$1"
    local target="$2"
    local outdir="$3"
    local output_file="$4"
    
    echo "Running discovery tool: $tool on $target"
    
    case "$tool" in
        amass)
            amass enum -d "$target" -o "$output_file" -config "$outdir/amass_config.ini"
            ;;
        subfinder)
            subfinder -d "$target" -o "$output_file" -t $THREADS
            ;;
        assetfinder)
            assetfinder --subs-only "$target" > "$output_file"
            ;;
        findomain)
            findomain -t "$target" -o | grep -v "^$" > "$output_file"
            ;;
    esac
    
    # Log discovered subdomains
    if [ -s "$output_file" ]; then
        while IFS= read -r subdomain; do
            log_finding "$tool" "subdomain" "$subdomain" "Discovered subdomain" "info" 0.9
        done < "$output_file"
    fi
}

run_nmap() {
    local target="$1"
    local outdir="$2"
    local output_file="$3"
    
    echo "Running Nmap scan on $target"
    
    # First run a quick scan to find open ports
    local quick_scan="$outdir/nmap_quick.xml"
    nmap -T4 -sS -p- --min-rate 1000 -oX "$quick_scan" "$target"
    
    # Extract open ports
    local open_ports=$(xmlstarlet sel -t -m "//port/state[@state='open']/../@portid" -v . -n "$quick_scan" 2>/dev/null | tr '\n' ',' | sed 's/,$//')
    
    if [ -z "$open_ports" ]; then
        echo "No open ports found on $target"
        return
    fi
    
    # Run a detailed scan on open ports
    nmap -T4 -A -sV -sC -p "$open_ports" -oA "$outdir/nmap_scan" "$target"
    
    # Convert to HTML for better readability
    if command -v xsltproc &> /dev/null; then
        xsltproc "$outdir/nmap_scan.xml" -o "$outdir/nmap_scan.html"
    fi
    
    # Parse Nmap results and log findings
    while IFS= read -r line; do
        if [[ "$line" =~ ^[0-9]+/tcp.*open.*(http|https|ssl) ]]; then
            local port=$(echo "$line" | cut -d/ -f1)
            local service=$(echo "$line" | awk '{print $3}')
            local url=""
            
            if [[ "$service" == "ssl"* ]] || [ "$port" -eq 443 ]; then
                url="https://${target}:${port}"
            else
                url="http://${target}:${port}"
            fi
            
            log_finding "nmap" "http_service" "$url" "$service service detected on port $port" "info" 1.0
        fi
    done < <(grep -E '^[0-9]+/tcp.*open' "$outdir/nmap_scan.nmap" 2>/dev/null || true)
}

run_nuclei() {
    local target="$1"
    local outdir="$2"
    local output_file="$3"
    
    echo "Running Nuclei scan on $target"
    
    # Get list of web services from findings
    local web_services=($(sqlite3 "$RESULTS_DB" "
    SELECT DISTINCT target FROM findings 
    WHERE type IN ('http_service', 'https_service');"))
    
    if [ ${#web_services[@]} -eq 0 ]; then
        echo "No web services found to scan with Nuclei"
        return
    fi
    
    # Run Nuclei on each web service
    for url in "${web_services[@]}"; do
        echo "Scanning $url with Nuclei..."
        nuclei -u "$url" -o "$output_file" -t ~/nuclei-templates/ -severity medium,high,critical
        
        # Parse Nuclei findings
        if [ -s "$output_file" ]; then
            while IFS= read -r finding; do
                local template=$(echo "$finding" | jq -r '.template' 2>/dev/null)
                local info=$(echo "$finding" | jq -r '.info.severity' 2>/dev/null)
                local severity=$(echo "$info" | jq -r '.severity' 2>/dev/null)
                local description=$(echo "$info" | jq -r '.description' 2>/dev/null)
                
                log_finding "nuclei" "vulnerability" "$url" "$template: $description" "$severity" 0.9 "$finding"
            done < <(jq -c '.' "$output_file" 2>/dev/null || cat "$output_file")
        fi
    done
}

run_generic_tool() {
    local tool="$1"
    local target="$2"
    local outdir="$3"
    local output_file="$4"
    
    echo "Running $tool on $target"
    
    # This is a simplified example - in a real implementation, you would have
    # specific handling for each tool with appropriate arguments and output parsing
    "$tool" "$target" > "$output_file" 2>&1 || true
}

# ----------------------------
# Output Parsers
# ----------------------------
parse_tool_output() {
    local tool="$1"
    local output_file="$2"
    
    # This is a simplified example - in a real implementation, you would have
    # specific parsing logic for each tool's output format
    case "$tool" in
        amass|subfinder|assetfinder|findomain)
            # Already handled in the discovery tool runner
            ;;
        nmap|nmap_advanced)
            # Already handled in the Nmap runner
            ;;
        nuclei|nuclei_templates)
            # Already handled in the Nuclei runner
            ;;
        *)
            # Generic output parsing could go here
            # For example, looking for common patterns in the output
            if grep -q -i -E '(vulnerable|exploit|CVE-|CWE-)' "$output_file"; then
                log_finding "$tool" "potential_vulnerability" "$target" "Potential vulnerability found in $tool output" "info" 0.5
            fi
            ;;
    esac
}

# ----------------------------
# Helper Functions
# ----------------------------
show_help() {
    cat <<EOF
AMODA - Advanced Multi-Objective Detection & Analysis

Usage: $0 -t TARGET -o OUTDIR [OPTIONS]

Required arguments:
  -t TARGET    Target to scan (domain, IP, or IP range)
  -o OUTDIR    Output directory for results

Options:
  -T THREADS   Number of threads to use (default: 10)
  --extras     Run additional, non-essential tools
  --aggressive Run more intrusive tests (requires confirmation)
  --yes        Skip all confirmation prompts
  --no-color   Disable colored output
  --upload     Upload results to a remote server (not implemented)
  --discord    Discord webhook URL for notifications (not implemented)
  -h, --help   Show this help message

Examples:
  # Basic scan
  $0 -t example.com -o ./results
  
  # Aggressive scan with more threads
  $0 -t 192.168.1.0/24 -o ./scan_results -T 20 --aggressive
  
  # Skip confirmation prompts
  $0 -t example.com -o ./results --yes
EOF
}

# ----------------------------
# Entry Point
# ----------------------------
# Only run main if script is executed directly
if [[ "${BASH_SOURCE[0]}" == "${0}" ]]; then
    main "$@"
fi

# ----------------------------
# Parse args
# ----------------------------
while [[ $# -gt 0 ]]; do
  case "$1" in
    -t) TARGET="$2"; shift 2;;
    -o) OUTDIR="$2"; shift 2;;
    -T) THREADS="$2"; shift 2;;
    --extras) EXTRAS=1; shift;;
    --aggressive) AGGRESSIVE=1; shift;;
    --yes|-y) SKIP_CONFIRM=1; shift;;
    --no-color) NO_COLOR=1; shift;;
    --upload) UPLOAD="$2"; shift 2;;
    --discord) DISCORD="$2"; shift 2;;
    -h|--help)
      cat <<'USAGE'
Usage: amoda.sh -t <target> -o <outdir> [options]

Options:
  -t <target>        Target domain (or host)
  -o <outdir>        Output directory (AMODA will create a run subdir)
  -T <threads>       Threads/concurrency for tools (default 10)
  --extras           Run optional tools (less-frequent)
  --aggressive       Enable advanced/intrusive vulnerability checks (requires confirmation)
  --yes, -y          Skip interactive confirmation (use responsibly)
  --no-color         Disable ANSI colors
  --upload PROVIDER  Stubbed upload: s3|gcs|do
  --discord WEBHOOK  Post a completion message to Discord webhook
USAGE
      exit 0;;
    *) echo "Unknown arg: $1" >&2; exit 1;;
  esac
done

if [ -z "$TARGET" ] || [ -z "$OUTDIR" ]; then
  echo "ERROR: -t target and -o outdir are required." >&2
  exit 1
fi

# ----------------------------
# Color helpers
# ----------------------------
if [ "${NO_COLOR:-0}" -eq 1 ] || [ -n "${AMODA_NO_COLOR:-}" ]; then
  RED=""; GREEN=""; YELLOW=""; BLUE=""; CYAN=""; NC=""
else
  RED="\033[0;31m"; GREEN="\033[0;32m"; YELLOW="\033[1;33m"; BLUE="\033[1;34m"; CYAN="\033[0;36m"; NC="\033[0m"
fi

# ----------------------------
# Banner & logging setup
# ----------------------------
print_banner_terminal(){
  cat <<'BANNER'
    █████╗ ███╗   ███╗ ███╗   ███╗ █████╗ 
   ██╔══██╗████╗ ████║ ████╗ ████║██╔══██╗
   ███████║██╔████╔██║ ██╔████╔██║███████║
   ██╔══██║██║╚██╔╝██║ ██║╚██╔╝██║██╔══██║
   ██║  ██║██║ ╚═╝ ██║ ██║ ╚═╝ ██║██║  ██║
   ╚═╝  ╚═╝╚═╝     ╚═╝ ╚═╝     ╚═╝╚═╝  ╚═╝
BANNER
  printf "%b\n" "${YELLOW}AMODA — Advanced Multi-Objective Detection & Analysis${NC}"
  printf "%b\n\n" "${CYAN}Interactive UI enabled. Logs will be saved to the run directory.${NC}"
}

print_banner_terminal

# create run dir + logging
mkdir -p "$OUTDIR"
OUTROOT="${OUTDIR}/amoda_run_${RUNID}"
mkdir -p "$OUTROOT"
LOGFILE="${OUTROOT}/amoda.log"

# preserve interactive fd
exec 3>&1
# redirect stdout/stderr to logfile
exec 1>>"${LOGFILE}" 2>&1

term_echo(){ printf "%b\n" "$*" >&3; }

term_echo "${CYAN}Started AMODA run:${NC} ${RUNID}"
term_echo "${CYAN}Target:${NC} ${TARGET}"
term_echo "${CYAN}Output:${NC} ${OUTROOT}"
term_echo ""

# ----------------------------
# Aggressive confirmation
# ----------------------------
if [ "$AGGRESSIVE" -eq 1 ]; then
  if [ "$SKIP_CONFIRM" -eq 1 ]; then
    term_echo "${YELLOW}Aggressive mode requested and --yes provided: continuing in AGGRESSIVE mode.${NC}"
  else
    term_echo "${YELLOW}AGGRESSIVE mode requested. This will run intrusive scans (sqlmap, bruteforce attempts, active fuzzing).${NC}"
    term_echo "${YELLOW}Type ${GREEN}YES${YELLOW} or ${GREEN}Y${YELLOW} (case-insensitive) to confirm you have explicit permission for target: ${CYAN}${TARGET}${NC}"
    term_echo -n "${YELLOW}Confirm: ${NC}"
    # read from /dev/tty prefer interactive terminal
    if read -r -u 0 CONFIRM; then :; else read -r CONFIRM < /dev/tty || CONFIRM=""; fi
    CONF_UPPER="$(printf "%s" "${CONFIRM}" | tr '[:lower:]' '[:upper:]' | tr -d '[:space:]')"
    if [[ "${CONF_UPPER}" != "YES" && "${CONF_UPPER}" != "Y" ]]; then
      term_echo "${RED}Confirmation not received (you typed: '${CONFIRM}'). Exiting.${NC}"
      exit 1
    fi
    term_echo "${GREEN}Confirmation received — continuing in AGGRESSIVE mode.${NC}"
  fi
fi

# ----------------------------
# Spinner & helpers
# ----------------------------
_spinner(){
  local pid=$1; local prefix="$2"
  local delay=0.08; local spinstr='|/-\'
  while kill -0 "$pid" 2>/dev/null; do
    for (( i=0; i<${#spinstr}; i++ )); do
      printf >&3 "\r${CYAN}%s [%c]${NC}" "$prefix" "${spinstr:i:1}"
      sleep $delay
    done
  done
  printf >&3 "\r${GREEN}%s [✓]${NC}\n" "$prefix"
}

TOOLS_DIR="./tools"
find_tool_script(){
  local name="$1"
  candidates=(
    "${TOOLS_DIR}/${name}.sh"
    "${TOOLS_DIR}/$(echo "$name" | tr '[:upper:]' '[:lower:]').sh"
    "${TOOLS_DIR}/$(echo "$name" | sed 's/[^a-zA-Z0-9]/-/g' | tr '[:upper:]' '[:lower:]').sh"
  )
  for c in "${candidates[@]}"; do [ -f "$c" ] && { echo "$c"; return 0; }; done
  return 1
}

declare -A TOOL_STATUS
set_tool_status(){ TOOL_STATUS[$1]="$2"; }
get_tool_status(){ echo "${TOOL_STATUS[$1]:-unknown}"; }

run_tool_script(){
  local toolname="$1"; local extra_args="$2"
  local script
  if ! script="$(find_tool_script "$toolname")"; then
    term_echo "${YELLOW}[!] Script for ${toolname} not found — skipping.${NC}"
    set_tool_status "$toolname" "missing"
    return
  fi
  local tlog="${OUTROOT}/${toolname}__${TARGET//\//_}.log"
  term_echo "[*] Queued  $toolname"
  set_tool_status "$toolname" "queued"
  bash "$script" -t "$TARGET" -o "$OUTROOT" -T "$THREADS" $extra_args >> "$tlog" 2>&1 &
  pid=$!; set_tool_status "$toolname" "running"
  _spinner "$pid" "$toolname"
  wait "$pid" 2>/dev/null || true
  set_tool_status "$toolname" "done"
  if [ -s "$tlog" ]; then
    term_echo "[✓] Done    $toolname (log: ${tlog})"
  else
    term_echo "[✓] Done    $toolname (no output)"
  fi
}

# ----------------------------
# Pipeline groups
# ----------------------------
PASSIVE_TOOLS=(amass subfinder assetfinder findomain crt.sh certspotter)
ARCHIVE_TOOLS=(gau waybackurls waybackpack gauplus crobat hakrawler)
HTTP_PROBE=(httpx httprobe whatweb wappalyzer nikto httpie)
DIR_TOOLS=(ffuf gobuster feroxbuster dirb dirbuster wfuzz)
VULN_TOOLS=(nuclei wpscan openvas nessus)
ADV_VULN_TOOLS=(sqlmap dalfox xsstrike)  # additional advanced wrappers exist: sqlmap/dalfox/xsstrike

# ----------------------------
# Stage 1 — Passive discovery
# ----------------------------
term_echo "${BLUE}[Stage 1] Passive subdomain/asset discovery${NC}"
for t in "${PASSIVE_TOOLS[@]}"; do run_tool_script "$t" ""; done

# Merge all subdomain outputs into canonical all_subdomains.txt
ALL_SUBDOM="${OUTROOT}/all_subdomains.txt"
: > "$ALL_SUBDOM"
# pick up common per-tool output filenames created by wrappers (amass_subtarget, subfinder_subtarget, etc)
for f in "${OUTROOT}"/*amass_* "${OUTROOT}"/*subfinder_* "${OUTROOT}"/*assetfinder_* "${OUTROOT}"/*findomain_* "${OUTROOT}"/*crt.sh_* "${OUTROOT}"/*certspotter_* 2>/dev/null; do
  [ -f "$f" ] && cat "$f" >> "$ALL_SUBDOM"
done
# dedupe & cleanup
sort -u "$ALL_SUBDOM" -o "$ALL_SUBDOM" || true
if [ -s "$ALL_SUBDOM" ]; then term_echo "${GREEN}[✓] Combined subdomains saved: ${ALL_SUBDOM}${NC}"; else term_echo "${YELLOW}[!] No subdomains produced in Stage 1${NC}"; fi

# ----------------------------
# Stage 2 — Archive / URL collection
# ----------------------------
term_echo "${BLUE}[Stage 2] Archive / URL collection${NC}"
for t in "${ARCHIVE_TOOLS[@]}"; do run_tool_script "$t" ""; done

# Merge archive outputs -> all_urls.txt
ALL_URLS="${OUTROOT}/all_urls.txt"
: > "$ALL_URLS"
for f in "${OUTROOT}"/*waybackurls_* "${OUTROOT}"/*gau_* "${OUTROOT}"/*waybackpack_* "${OUTROOT}"/*gauplus_* "${OUTROOT}"/*crobat_* "${OUTROOT}"/*hakrawler_* 2>/dev/null; do
  [ -f "$f" ] && cat "$f" >> "$ALL_URLS"
done
# dedupe and basic cleanup
sort -u "$ALL_URLS" -o "$ALL_URLS" || true
# normalize (remove fragments)
sed -i 's/#.*$//g' "$ALL_URLS" 2>/dev/null || true
if [ -s "$ALL_URLS" ]; then term_echo "${GREEN}[✓] Combined URLs saved: ${ALL_URLS}${NC}"; else term_echo "${YELLOW}[!] No archive URLs found${NC}"; fi

# ----------------------------
# Stage 3 — HTTP probing & fingerprinting
# ----------------------------
term_echo "${BLUE}[Stage 3] HTTP probing & fingerprinting${NC}"
HTTPX_OUT="${OUTROOT}/httpx_probed.txt"
# prefer probing URL list if present
if [ -s "$ALL_URLS" ] && command -v httpx >/dev/null 2>&1; then
  term_echo "${CYAN}Probing URLs with httpx -> ${HTTPX_OUT}${NC}"
  httpx -l "$ALL_URLS" -silent -status-code -title -o "$HTTPX_OUT" || true
else
  for t in "${HTTP_PROBE[@]}"; do run_tool_script "$t" ""; done
fi
if [ -s "$HTTPX_OUT" ]; then term_echo "${GREEN}[✓] httpx probe finished: ${HTTPX_OUT}${NC}"; else term_echo "${YELLOW}[!] No httpx output${NC}"; fi

# ----------------------------
# Stage 4 — Directory / content discovery (extras)
# ----------------------------
term_echo "${BLUE}[Stage 4] Directory / content discovery${NC}"
if [ "$EXTRAS" -eq 1 ]; then
  for t in "${DIR_TOOLS[@]}"; do run_tool_script "$t" ""; done
else
  for t in "${DIR_TOOLS[@]}"; do term_echo "${YELLOW}[SKIP] ${t} (extras disabled)${NC}"; set_tool_status "$t" "skipped"; done
fi

# ----------------------------
# Stage 5 — Vulnerability templates & checks
# ----------------------------
term_echo "${BLUE}[Stage 5] Vulnerability templates & checks${NC}"
for t in "${VULN_TOOLS[@]}"; do run_tool_script "$t" ""; done

# ----------------------------
# Stage 6 — Advanced vulnerability checks (SQLi / XSS / CSRF / CORS / Header-injection)
#         Only run when --aggressive is set (to avoid destructive scans)
# ----------------------------
term_echo "${BLUE}[Stage 6] Advanced vulnerability checks (SQLi, XSS, CSRF, CORS, header-injection)${NC}"
if [ "$AGGRESSIVE" -eq 1 ]; then
  term_echo "${YELLOW}Advanced checks are intrusive — make sure you have permission.${NC}"

  # 6A) SQL Injection: run sqlmap against probed URLs file (if available)
  if [ -s "$HTTPX_OUT" ] && command -v sqlmap >/dev/null 2>&1; then
    term_echo "${CYAN}Launching sqlmap (targets: ${HTTPX_OUT})${NC}"
    SQLMAP_OUTDIR="${OUTROOT}/sqlmap"
    mkdir -p "$SQLMAP_OUTDIR"
    # run in batch with moderate threads; this can be slow — consider fine-tuning (and uncomment in commands.conf if you prefer)
    term_echo "${CYAN}Running sqlmap -m ${HTTPX_OUT} --batch --threads=4 --output-dir=${SQLMAP_OUTDIR}${NC}"
    # Note: run_tool_script wrapper prefers wrappers; but we call sqlmap directly here to allow -m file usage
    sqlmap -m "$HTTPX_OUT" --batch --threads=4 --output-dir="$SQLMAP_OUTDIR" >> "${OUTROOT}/sqlmap__${TARGET//\//_}.log" 2>&1 || true
    term_echo "${GREEN}sqlmap finished (logs: ${OUTROOT}/sqlmap__${TARGET//\//_}.log)${NC}"
  else
    term_echo "${YELLOW}sqlmap skipped (no httpx results or sqlmap not installed)${NC}"
  fi

  # 6B) XSS scanning: use dalfox/xsstrike against URL list (if installed)
  if [ -s "$ALL_URLS" ]; then
    # prefer dalfox if available
    if command -v dalfox >/dev/null 2>&1; then
      term_echo "${CYAN}Running dalfox passive scan on URL list${NC}"
      dalfox file "$ALL_URLS" -o "${OUTROOT}/dalfox__${TARGET//\//_}.json" --quiet >> "${OUTROOT}/dalfox__${TARGET//\//_}.log" 2>&1 || true
      term_echo "${GREEN}dalfox finished (json: ${OUTROOT}/dalfox__${TARGET//\//_}.json)${NC}"
    elif command -v xsstrike >/dev/null 2>&1; then
      term_echo "${CYAN}Running xsstrike on top N URLs${NC}"
      head -n 200 "$ALL_URLS" | xsstrike -u - -o "${OUTROOT}/xsstrike__${TARGET//\//_}.txt" >> "${OUTROOT}/xsstrike__${TARGET//\//_}.log" 2>&1 || true
      term_echo "${GREEN}xsstrike finished${NC}"
    else
      term_echo "${YELLOW}XSS scanners (dalfox/xsstrike) not found — skipping XSS stage${NC}"
    fi
  else
    term_echo "${YELLOW}No URL list for XSS scanning${NC}"
  fi

  # 6C) CORS misconfiguration scan: lightweight, checks for Access-Control-Allow-Origin or reflection of Origin
  if [ -s "$HTTPX_OUT" ]; then
    term_echo "${CYAN}Running lightweight CORS checks (this is passive/low-impact)${NC}"
    CORS_LOG="${OUTROOT}/cors_checks.txt"
    : > "$CORS_LOG"
    ORIGIN_TEST="https://evil.example"
    # iterate hosts (unique origins) from httpx output
    cut -f1 -d$'\t' "$HTTPX_OUT" 2>/dev/null | sort -u | while IFS= read -r url; do
      # send a single HEAD request with an Origin header
      hdrs=$(curl -s -I -H "Origin: ${ORIGIN_TEST}" --max-time 10 "$url" || true)
      if echo "$hdrs" | grep -qi "Access-Control-Allow-Origin"; then
        # detect wildcard or reflection
        if echo "$hdrs" | grep -qi "Access-Control-Allow-Origin: \\*"; then
          echo "[CORS][WILDCARD] $url" >> "$CORS_LOG"
        elif echo "$hdrs" | grep -i "Access-Control-Allow-Origin: ${ORIGIN_TEST}" >/dev/null 2>&1; then
          echo "[CORS][REFLECTS_ORIGIN] $url" >> "$CORS_LOG"
        else
          echo "[CORS][HEADER_PRESENT] $url -- $(echo "$hdrs" | grep -i 'Access-Control-Allow-Origin' | tr -d '\r')" >> "$CORS_LOG"
        fi
      fi
    done
    if [ -s "$CORS_LOG" ]; then term_echo "${GREEN}[✓] CORS check produced results: ${CORS_LOG}${NC}"; else term_echo "${YELLOW}[!] No CORS issues found (or none detected)${NC}"; fi
  else
    term_echo "${YELLOW}Skipping CORS checks (no probed hosts)${NC}"
  fi

  # 6D) CSRF detection (quick heuristic): look for forms missing CSRF tokens
  if [ -s "$ALL_URLS" ] && command -v pup >/dev/null 2>&1; then
    term_echo "${CYAN}Running basic CSRF token discovery (using pup) — this is lightweight${NC}"
    CSRF_LOG="${OUTROOT}/csrf_checks.txt"
    : > "$CSRF_LOG"
    # test only HTML pages discovered via httpx
    grep -E '^http' "$ALL_URLS" | head -n 200 | while IFS= read -r page; do
      html=$(curl -sL --max-time 10 "$page" || true)
      if [ -n "$html" ]; then
        # find forms and check for common CSRF hidden inputs (csrf, token, _csrf, authenticity_token)
        forms=$(printf "%s" "$html" | pup 'form json{}' 2>/dev/null || true)
        if [ -n "$forms" ]; then
          # crude check: if any form does NOT contain input[name*=csrf|token|authenticity_token]
          has_token=$(printf "%s" "$forms" | grep -Ei 'name.*(csrf|token|authenticity_token)' || true)
          if [ -z "$has_token" ]; then
            echo "[CSRF][POTENTIAL] $page" >> "$CSRF_LOG"
          fi
        fi
      fi
    done
    if [ -s "$CSRF_LOG" ]; then term_echo "${GREEN}[✓] CSRF heuristics produced results: ${CSRF_LOG}${NC}"; else term_echo "${YELLOW}[!] No obvious CSRF issues found (heuristic)${NC}"; fi
  else
    term_echo "${YELLOW}CSRF heuristic skipped (need pup installed and URL list); install pup or skip${NC}"
  fi

  # 6E) Header injection / header reflection tests (lightweight)
  if [ -s "$HTTPX_OUT" ]; then
    term_echo "${CYAN}Running header-injection heuristics (lightweight)${NC}"
    HDR_LOG="${OUTROOT}/header_injection.txt"
    : > "$HDR_LOG"
    PAYLOAD='injection-test-"<script>alert(1)</script>'
    cut -f1 -d$'\t' "$HTTPX_OUT" | sort -u | head -n 200 | while IFS= read -r url; do
      # send custom header and check if payload is reflected in body
      body=$(curl -sL -H "X-Testing: ${PAYLOAD}" --max-time 10 "$url" || true)
      if [ -n "$body" ] && printf "%s" "$body" | grep -F "$PAYLOAD" >/dev/null 2>&1; then
        echo "[HEADER_INJECTION][REFLECTS] $url" >> "$HDR_LOG"
      fi
    done
    if [ -s "$HDR_LOG" ]; then term_echo "${GREEN}[✓] Header injection candidates: ${HDR_LOG}${NC}"; else term_echo "${YELLOW}[!] No header reflection found${NC}"; fi
  else
    term_echo "${YELLOW}Skipping header injection tests (no probed hosts)${NC}"
  fi

else
  term_echo "${YELLOW}[SKIP] Advanced vulnerability checks skipped (use --aggressive to enable)${NC}"
fi

# ----------------------------
# Run parse_findings to collect and normalize findings
# ----------------------------
term_echo "${BLUE}[Stage 7] Parsing & summarizing findings${NC}"
if [ -x "${TOOLS_DIR}/parse_findings.sh" ]; then
  bash "${TOOLS_DIR}/parse_findings.sh" -d "${OUTROOT}" -t "${TARGET}"
  term_echo "${GREEN}[✓] Findings parsed and summary available at ${OUTROOT}/vulns_summary.txt${NC}"
else
  term_echo "${YELLOW}[!] parse_findings.sh not found in tools/ — skipping parse step${NC}"
fi

# ----------------------------
# Archive results
# ----------------------------
ARCHIVE="${OUTROOT}.tar.gz"
tar -C "$(dirname "$OUTROOT")" -czf "${ARCHIVE}" "$(basename "$OUTROOT")" || true
term_echo "${GREEN}[✓] Archive created: ${ARCHIVE}${NC}"

# ----------------------------
# Upload stub
# ----------------------------
if [ -n "$UPLOAD" ]; then
  term_echo "${YELLOW}Upload requested (${UPLOAD}) — configure upload commands in amoda.sh${NC}"
fi

# ----------------------------
# Discord webhook (if provided)
# ----------------------------
if [ -n "$DISCORD" ]; then
  SUMMARY="AMODA run ${RUNID} finished for ${TARGET}. Archive: ${ARCHIVE}"
  curl -s -H "Content-Type: application/json" -X POST -d "{\"content\":\"${SUMMARY}\"}" "${DISCORD}" >/dev/null 2>&1 || true
  term_echo "${GREEN}[✓] Discord webhook posted${NC}"
fi

term_echo "${GREEN}[✓] AMODA finished. Results: ${OUTROOT}${NC}"

# restore stdout to terminal
exec 1>&3 3>&-

exit 0
