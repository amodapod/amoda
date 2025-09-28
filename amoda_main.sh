#!/usr/bin/env bash
# AMODA - Advanced Modular Offensive Discovery Automation
# Unified interface for all security testing tools

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Load environment variables
if [ -f ".env" ]; then
    export $(grep -v '^#' .env | xargs)
    echo -e "${GREEN}[+] Loaded environment variables from .env${NC}"
else
    echo -e "${YELLOW}[!] Warning: .env file not found. Some tools may require API keys.${NC}"
fi

# Set default values
TOOLS_DIR="./tools"
OUTPUT_DIR="./output"
LOG_DIR="./logs"
THREADS=20
WORDLIST="/usr/share/wordlists/dirb/common.txt"

# Create necessary directories
mkdir -p "$OUTPUT_DIR" "$LOG_DIR"

# Function to display the main menu
show_menu() {
    clear
    echo -e "${BLUE}╔══════════════════════════════════════════╗"
    echo -e "║          AMODA - Security Toolkit           ║"
    echo -e "╠══════════════════════════════════════════╣"
    echo -e "║ 1.  Domain Reconnaissance               ║"
    echo -e "║ 2.  Port Scanning                       ║"
    echo -e "║ 3.  Web Application Testing             ║"
    echo -e "║ 4.  Vulnerability Scanning              ║"
    echo -e "║ 5.  Password Attacks                    ║"
    echo -e "║ 6.  API Security Testing                ║"
    echo -e "║ 7.  Network Scanning                    ║"
    echo -e "║ 8.  SSL/TLS Testing                    ║"
    echo -e "║ 9.  OSINT Tools                        ║"
    echo -e "║ 10. Reporting & Analysis                ║"
    echo -e "║                                        ║"
    echo -e "║ 0.  Exit                               ║"
    echo -e "╚══════════════════════════════════════════╝${NC}"
    echo -n "Select an option (0-10): "
}

# Function to run a tool with error handling
run_tool() {
    local tool_name=$1
    local tool_path="$TOOLS_DIR/$tool_name"
    local log_file="$LOG_DIR/${tool_name%.*}.log"
    
    echo -e "\n${BLUE}[*] Running $tool_name...${NC}"
    echo -e "Log file: $log_file"
    
    if [ ! -f "$tool_path" ]; then
        echo -e "${RED}[!] Error: $tool_name not found at $tool_path${NC}"
        return 1
    fi
    
    # Make the script executable
    chmod +x "$tool_path"
    
    # Execute the tool and log output
    "$tool_path" "$@" 2>&1 | tee "$log_file"
    
    local status=${PIPESTATUS[0]}
    if [ $status -eq 0 ]; then
        echo -e "${GREEN}[+] $tool_name completed successfully${NC}"
    else
        echo -e "${RED}[!] $tool_name failed with status $status${NC}"
    fi
    
    return $status
}

# Domain Reconnaissance menu
domain_recon_menu() {
    while true; do
        clear
        echo -e "${BLUE}╔══════════════════════════════════════════╗"
        echo -e "║          Domain Reconnaissance           ║"
        echo -e "╠══════════════════════════════════════════╣"
        echo -e "║ 1.  Subdomain Enumeration (amass)        ║"
        echo -e "║ 2.  Subdomain Enumeration (subfinder)    ║"
        echo -e "║ 3.  Subdomain Enumeration (assetfinder)  ║"
        echo -e "║ 4.  Findomain                            ║"
        echo -e "║ 5.  Subdomain Takeover Check (subjack)   ║"
        echo -e "║ 6.  DNS Reconnaissance (dnsrecon)        ║"
        echo -e "║ 7.  Wayback Machine URLs (waybackurls)   ║"
        echo -e "║ 8.  Google Dorks (dorking_tool)          ║"
        echo -e "║ 9.  Back to Main Menu                    ║"
        echo -e "╚══════════════════════════════════════════╝${NC}"
        echo -n "Select an option (1-9): "
        
        read -r choice
        case $choice in
            1) run_tool "amass.sh" ;;
            2) run_tool "subfinder.sh" ;;
            3) run_tool "assetfinder.sh" ;;
            4) run_tool "findomain.sh" ;;
            5) run_tool "subjack.sh" ;;
            6) run_tool "dnsrecon.sh" ;;
            7) run_tool "waybackurls.sh" ;;
            8) run_tool "dorking_tool.sh" ;;
            9) break ;;
            *) echo -e "${RED}[!] Invalid option${NC}" ; sleep 1 ;;
        esac
        echo -e "\nPress Enter to continue..."
        read -r
    done
}

# Web Application Testing menu
web_app_menu() {
    while true; do
        clear
        echo -e "${BLUE}╔══════════════════════════════════════════╗"
        echo -e "║          Web Application Testing          ║"
        echo -e "╠══════════════════════════════════════════╣"
        echo -e "║ 1.  Directory Brute Force (gobuster)     ║"
        echo -e "║ 2.  Directory Brute Force (dirb)         ║"
        echo -e "║ 3.  Directory Brute Force (ffuf)         ║"
        echo -e "║ 4.  Parameter Discovery (arjun)          ║"
        echo -e "║ 5.  XSS Scanning (dalfox)               ║"
        echo -e "║ 6.  SQL Injection (sqlmap)              ║"
        echo -e "║ 7.  Command Injection (commix)          ║"
        echo -e "║ 8.  Back to Main Menu                   ║"
        echo -e "╚══════════════════════════════════════════╝${NC}"
        echo -n "Select an option (1-8): "
        
        read -r choice
        case $choice in
            1) run_tool "gobuster.sh" ;;
            2) run_tool "dirb.sh" ;;
            3) run_tool "ffuf.sh" ;;
            4) run_tool "arjun.sh" ;;
            5) run_tool "dalfox.sh" ;;
            6) run_tool "sqlmap.sh" ;;
            7) run_tool "commix.sh" ;;
            8) break ;;
            *) echo -e "${RED}[!] Invalid option${NC}" ; sleep 1 ;;
        esac
        echo -e "\nPress Enter to continue..."
        read -r
    done
}

# Vulnerability Scanning menu
vuln_scan_menu() {
    while true; do
        clear
        echo -e "${BLUE}╔══════════════════════════════════════════╗"
        echo -e "║          Vulnerability Scanning          ║"
        echo -e "╠══════════════════════════════════════════╣"
        echo -e "║ 1.  Nuclei Templates                     ║"
        echo -e "║ 2.  Nikto Scan                          ║"
        echo -e "║ 3.  Nikto+ (Enhanced)                   ║"
        echo -e "║ 4.  WPScan (WordPress)                  ║"
        echo -e "║ 5.  WhatWeb                             ║"
        echo -e "║ 6.  Back to Main Menu                   ║"
        echo -e "╚══════════════════════════════════════════╝${NC}"
        echo -n "Select an option (1-6): "
        
        read -r choice
        case $choice in
            1) run_tool "nuclei_templates.sh" ;;
            2) run_tool "nikto.sh" ;;
            3) run_tool "nikto_plus.sh" ;;
            4) run_tool "wpscan.sh" ;;
            5) run_tool "whatweb.sh" ;;
            6) break ;;
            *) echo -e "${RED}[!] Invalid option${NC}" ; sleep 1 ;;
        esac
        echo -e "\nPress Enter to continue..."
        read -r
    done
}

# OSINT Tools menu
osint_menu() {
    while true; do
        clear
        echo -e "${BLUE}╔══════════════════════════════════════════╗"
        echo -e "║               OSINT Tools                 ║"
        echo -e "╠══════════════════════════════════════════╣"
        echo -e "║ 1.  Sherlock (Username Enumeration)       ║"
        echo -e "║ 2.  theHarvester (Email/Subdomains)      ║"
        echo -e "║ 3.  SpiderFoot (OSINT Automation)        ║"
        echo -e "║ 4.  Enhanced Dorking (Google/GitHub)     ║"
        echo -e "║ 5.  Back to Main Menu                    ║"
        echo -e "╚══════════════════════════════════════════╝${NC}"
        echo -n "Select an option (1-5): "
        
        read -r choice
        case $choice in
            1) run_tool "sherlock.sh" ;;
            2) run_tool "theharvester.sh" ;;
            3) run_tool "spiderfoot.sh" ;;
            4) 
                echo -n "Enter target (domain or username): "
                read -r target
                if [ -n "$target" ]; then
                    echo -n "Dork type (google/github/all): "
                    read -r dork_type
                    dork_type=${dork_type:-google}  # Default to google
                    run_tool "dorking_enhanced.sh" -t "$target" -d "$dork_type"
                else
                    echo -e "${RED}[!] Target cannot be empty${NC}"
                    sleep 1
                fi
                ;;
            5) break ;;
            *) echo -e "${RED}[!] Invalid option${NC}" ; sleep 1 ;;
        esac
        echo -e "\nPress Enter to continue..."
        read -r
    done
}

# Main program loop
while true; do
    show_menu
    read -r choice
    
    case $choice in
        1) domain_recon_menu ;;
        2) port_scan_menu ;;
        3) web_app_menu ;;
        4) vuln_scan_menu ;;
        5) run_tool "hydra.sh" ;;
        6) run_tool "sqlmap_api.sh" ;;
        7) run_tool "nmap_advanced.sh" ;;
        8) run_tool "testssl.sh" ;;
        9) osint_menu ;;
        10) echo -e "${YELLOW}Reporting feature coming soon!${NC}" ; sleep 2 ;;
        0) 
            echo -e "${GREEN}[+] Exiting AMODA. Happy Hacking!${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}[!] Invalid option. Please try again.${NC}"
            sleep 1
            ;;
    esac
    
    echo -e "\nPress Enter to continue..."
    read -r
    
    # Small delay to ensure the user can see the output
    sleep 1
done
