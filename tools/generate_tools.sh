#!/usr/bin/env bash
# tools/generate_full_toolset.sh
# Generates a large set of AMODA tool wrappers with safe defaults.
# Place this file in ./tools and run it from project root:
# chmod +x tools/generate_full_toolset.sh
# ./tools/generate_full_toolset.sh

set -euo pipefail
IFS=$'\n\t'

TOOLS_DIR="$(cd "$(dirname "$0")" && pwd)"
PROJECT_ROOT="$(cd "${TOOLS_DIR}/.." && pwd)"
CMDS_CONF="${PROJECT_ROOT}/commands.conf"

mkdir -p "${TOOLS_DIR}"

# List of tool keys (sanitized names should match filenames)
TOOL_KEYS=(
amass subfinder assetfinder findomain crt.sh certspotter gau waybackurls waybackpack gauplus crobat hakrawler meg
dnsrecon massdns
nmap masscan naabu unicornscan zmap amap
httpx httprobe whatweb wappalyzer httpie nikto
ffuf gobuster feroxbuster dirb dirbuster wfuzz tfuzz autorecon burp
nuclei openvas nessus qualys acunetix rapid7 pentest-tools wpscan
dalfox xsstrike xsser kxss knockpy reflected-xss-scanner
sqlmap jsql NoSQLMap BBQsql Whitewidow DSSS sqlninja sqlsus
recon-ng AutoRecon hunter subjack chamar pscan
scrapy spiderfoot gowitness aquatone eyewitness
payloadsAllTheThings fuzzdb seclists
droopescan joomscan cmsmap wpscan-cli
hydra medusa patator hashcat
jq yq xargs parallel mitm6 responder exiftool sslyze testssl.sh
SecLists payloadsAllTheThings fuzzdb dirbuster-wordlists rockyou
)

# Map safe invocation snippets for many tools; keys are lowercase
declare -A SAFE_CMD
SAFE_CMD["amass"]='amass enum -passive -d "{target}" -o "{outfile}.amass"'
SAFE_CMD["subfinder"]='subfinder -d "{target}" -silent > "{outfile}.subfinder"'
SAFE_CMD["assetfinder"]='assetfinder --subs-only "{target}" >> "{outfile}.assetfinder"'
SAFE_CMD["findomain"]='findomain -t "{target}" -u "{outfile}.findomain"'
SAFE_CMD["crt.sh"]='echo "See: https://crt.sh/?q=%25.{target}" > "{outfile}.crtsh"'
SAFE_CMD["certspotter"]='echo "Certspotter: use API/token - configure in commands.conf" > "{outfile}.certspotter"'
SAFE_CMD["gau"]='gau "{target}" | sort -u > "{outfile}.gau"'
SAFE_CMD["waybackurls"]='waybackurls "{target}" | sort -u > "{outfile}.waybackurls"'
SAFE_CMD["waybackpack"]='waybackpack "{target}" -o "{outfile}.waybackpack" || true'
SAFE_CMD["gauplus"]='echo "gauplus: add template to commands.conf if installed" > "{outfile}.gauplus"'
SAFE_CMD["crobat"]='crobat -s "{target}" > "{outfile}.crobat" 2>/dev/null || true'
SAFE_CMD["hakrawler"]='hakrawler -domain "{target}" >> "{outfile}.hakrawler" 2>/dev/null || true'
SAFE_CMD["meg"]='echo "meg/git enumeration: configure with tokens" > "{outfile}.meg"'
SAFE_CMD["dnsrecon"]='dnsrecon -d "{target}" -t std -o "{outfile}.dnsrecon" 2>/dev/null || true'
SAFE_CMD["massdns"]='echo "massdns requires resolvers; configure in commands.conf" > "{outfile}.massdns"'
SAFE_CMD["httpx"]='httpx -l "{outfile}.all_urls" -silent -status-code -title -json -o "{outfile}.httpx.json"'
SAFE_CMD["httprobe"]='cat "{outfile}.all_urls" | httprobe > "{outfile}.httprobe" 2>/dev/null || true'
SAFE_CMD["whatweb"]='whatweb "{target}" > "{outfile}.whatweb" 2>/dev/null || true'
SAFE_CMD["wappalyzer"]='echo "wappalyzer CLI: configure manual run" > "{outfile}.wappalyzer"'
SAFE_CMD["httpie"]='echo "httpie helper: run manually (http {target})" > "{outfile}.httpie"'
SAFE_CMD["nikto"]='nikto -h "{target}" -o "{outfile}.nikto" -Format txt 2>/dev/null || true'
SAFE_CMD["ffuf"]='# ffuf -u "https://{target}/FUZZ" -w /usr/share/seclists/Discovery/Web-Content/common.txt -t {threads} -of json -o "{outfile}.ffuf.json"'
SAFE_CMD["gobuster"]='# gobuster dir -u https://{target} -w /usr/share/wordlists/dirb/common.txt -t {threads} -o "{outfile}.gobuster.txt"'
SAFE_CMD["feroxbuster"]='# feroxbuster -u https://{target} -w /usr/share/seclists/Discovery/Web-Content/common.txt -t {threads} -o "{outfile}.ferox.json"'
SAFE_CMD["dirb"]='dirb "https://{target}" /usr/share/wordlists/dirb/common.txt -o "{outfile}.dirb" 2>/dev/null || true'
SAFE_CMD["dirbuster"]='echo "DirBuster: Java tool — run manually" > "{outfile}.dirbuster"'
SAFE_CMD["wfuzz"]='echo "wfuzz: configure payloads; aggressive by default" > "{outfile}.wfuzz"'
SAFE_CMD["nuclei"]='nuclei -target "{target}" -severity info -json -o "{outfile}.nuclei.json"'
SAFE_CMD["wpscan"]='wpscan --url "{target}" --enumerate vp --no-update -o "{outfile}.wpscan" 2>/dev/null || true'
SAFE_CMD["dalfox"]='echo "dalfox: add urls or injection points; configure in commands.conf" > "{outfile}.dalfox"'
SAFE_CMD["xsstrike"]='echo "xsstrike: active scanner - configure manually" > "{outfile}.xsstrike"'
SAFE_CMD["xsser"]='echo "xsser: active scanner - configure manually" > "{outfile}.xsser"'
SAFE_CMD["kxss"]='echo "kxss helper - configure manually" > "{outfile}.kxss"'
SAFE_CMD["knockpy"]='knockpy -i "{target}" -o "{outfile}.knockpy" || true'
SAFE_CMD["reflected-xss-scanner"]='echo "reflected-xss-scanner: add template" > "{outfile}.rxss"'
SAFE_CMD["sqlmap"]='# sqlmap -m "{outfile}.all_urls" --batch --threads={threads}  # AGGRESSIVE: enable only with permission'
SAFE_CMD["jsql"]='echo "jSQL: Java tool - configure manually" > "{outfile}.jsql"'
SAFE_CMD["nosqlmap"]='echo "NoSQLMap: configure manually" > "{outfile}.nosqlmap"'
SAFE_CMD["bbqsq l"]='echo "BBQSQL: configure manually" > "{outfile}.bbqsql"'
SAFE_CMD["whitewidow"]='echo "whitewidow: wrapper - configure manually" > "{outfile}.whitewidow"'
SAFE_CMD["sqlninja"]='echo "sqlninja: configure manually" > "{outfile}.sqlninja"'
SAFE_CMD["sqlsus"]='echo "sqlsus: configure manually" > "{outfile}.sqlsus"'
SAFE_CMD["recon-ng"]='echo "recon-ng: use interactive modules or define scripts" > "{outfile}.reconng"'
SAFE_CMD["autorecon"]='echo "AutoRecon: wrapper - configure carefully" > "{outfile}.autorecon"'
SAFE_CMD["subjack"]='subjack -w "{outfile}.all_subdomains" -t {threads} -a > "{outfile}.subjack" 2>/dev/null || true'
SAFE_CMD["subjack"]='echo "Use subjack manually or configure in commands.conf" > "{outfile}.subjack"'
SAFE_CMD["scrapy"]='echo "scrapy: write spider scripts; run manually" > "{outfile}.scrapy"'
SAFE_CMD["spiderfoot"]='echo "spiderfoot: GUI/API - configure manually" > "{outfile}.spiderfoot"'
SAFE_CMD["gowitness"]='echo "gowitness: capture screenshots from URL list (configure manually)" > "{outfile}.gowitness"'
SAFE_CMD["aquatone"]='echo "aquatone: capture/aggregation - configure manually" > "{outfile}.aquatone"'
SAFE_CMD["eyewitness"]='echo "eyewitness: visual triage - configure manually" > "{outfile}.eyewitness"'
SAFE_CMD["payloadsAllTheThings"]='echo "Clone payloadsAllTheThings: https://github.com/swisskyrepo/PayloadsAllTheThings" > "{outfile}.pat"'
SAFE_CMD["fuzzdb"]='echo "FuzzDB payloads - clone and reference" > "{outfile}.fuzzdb"'
SAFE_CMD["seclists"]='echo "SecLists repo - clone and reference" > "{outfile}.seclists"'
SAFE_CMD["droopescan"]='droopescan scan -u "{target}" -o "{outfile}.droopescan" 2>/dev/null || true'
SAFE_CMD["joomscan"]='echo "joomscan: configure manually" > "{outfile}.joomscan"'
SAFE_CMD["cmsmap"]='echo "cmsmap: configure manually" > "{outfile}.cmsmap"'
SAFE_CMD["wpscan-cli"]='wpscan --url "{target}" --enumerate u --no-update > "{outfile}.wpscan-cli" 2>/dev/null || true'
SAFE_CMD["hydra"]='# hydra -L users.txt -P passwords.txt {target} http-post-form "/login:username=^USER^&password=^PASS^:F=incorrect" -t {threads}  # AGGRESSIVE'
SAFE_CMD["medusa"]='echo "medusa: aggressive; configure only with permission" > "{outfile}.medusa"'
SAFE_CMD["patator"]='echo "patator: aggressive; configure only with permission" > "{outfile}.patator"'
SAFE_CMD["hashcat"]='echo "hashcat: offline cracking; use only on authorized hashes" > "{outfile}.hashcat"'
SAFE_CMD["jq"]='jq --version > "{outfile}.jq" 2>&1 || true'
SAFE_CMD["yq"]='yq --version > "{outfile}.yq" 2>&1 || true'
SAFE_CMD["xargs"]='xargs --version > "{outfile}.xargs" 2>&1 || true'
SAFE_CMD["parallel"]='parallel --version > "{outfile}.parallel" 2>&1 || true'
SAFE_CMD["mitm6"]='echo "mitm6: internal network tool — use ethically" > "{outfile}.mitm6"'
SAFE_CMD["responder"]='echo "responder: internal network tool — use ethically" > "{outfile}.responder"'
SAFE_CMD["exiftool"]='exiftool --ver > "{outfile}.exiftool" 2>&1 || true'
SAFE_CMD["sslyze"]='echo "sslyze: TLS scanner - configure manually" > "{outfile}.sslyze"'
SAFE_CMD["testssl.sh"]='echo "testssl.sh: TLS testing script - run manually" > "{outfile}.testssl"'

# Template for generated scripts
read -r -d '' SCRIPT_TMPL <<'EOF' || true
#!/usr/bin/env bash
# {tool}.sh — AMODA wrapper (auto-generated)
# Interface: -t target -o outdir -T threads [--extras] [--aggressive]
set -euo pipefail
IFS=$'\n\t'

usage(){ echo "Usage: $0 -t target -o outdir [-T threads] [--extras] [--aggressive]"; exit 1; }

TARGET=""; OUTDIR=""; THREADS=4; EXTRAS=0; AGGRESSIVE=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    -t) TARGET="$2"; shift 2;;
    -o) OUTDIR="$2"; shift 2;;
    -T) THREADS="$2"; shift 2;;
    --extras) EXTRAS=1; shift;;
    --aggressive) AGGRESSIVE=1; shift;;
    -h|--help) usage;;
    *) shift;;
  esac
done

[ -n "${TARGET}" ] || usage
mkdir -p "${OUTDIR}"

SAFE_OUTBASE="${OUTDIR}/{tool}_${{TARGET//\//_}}"
LOGFILE="${OUTDIR}/{tool}__${{TARGET//\//_}}.log"

# If commands.conf contains a template for this tool, prefer it (unless commented)
CMDS_CONF="{cmds}"
if [ -f "${{CMDS_CONF}}" ]; then
  tmpl=$(grep -m1 "^{tool}::" "${{CMDS_CONF}}" || true | sed 's/^{tool}:://')
  if [ -n "${{tmpl}}" ]; then
    # skip if commented in commands.conf
    if [[ "${{tmpl}}" =~ ^[[:space:]]*# ]]; then
      printf "[{tool}] Template commented in commands.conf; using default safe behavior\n" >> "${{LOGFILE}}"
    else
      # expand placeholders and run template, with a timeout if provided via env
      cmd="${{tmpl//\{target\}/$TARGET}}"
      cmd="${{cmd//\{outfile\}/$SAFE_OUTBASE}}"
      cmd="${{cmd//\{threads\}/$THREADS}}"
      printf "[{tool}] Running template: %s\n" "$cmd" >> "${{LOGFILE}}"
      # Timeout is optional per-tool; use TOOL_TIMEOUT env var fallback
      TIMEOUT_SEC="${{{tool^^}_TIMEOUT:-}${{DEFAULT_TIMEOUT:-}}"
      if command -v timeout >/dev/null 2>&1 && [ -n "$TIMEOUT_SEC" ]; then
        timeout "$TIMEOUT_SEC" bash -c "$cmd" >> "${{LOGFILE}}" 2>&1 || true
      else
        bash -c "$cmd" >> "${{LOGFILE}}" 2>&1 || true
      fi
      exit 0
    fi
  fi
fi

# Default safe action (if available)
{safe_block}

exit 0
EOF

# DEFAULT_TIMEOUT fallback (if no per-tool timeout set), empty means no forced timeout
DEFAULT_TIMEOUT=""

# Create each wrapper
for key in "${TOOL_KEYS[@]}"; do
  script_name="${TOOLS_DIR}/${key}.sh"
  # determine safe block (from SAFE_CMD map) — lowercase access
  safe="${SAFE_CMD[${key}]}"
  # fallback try lowercase key
  if [ -z "${safe:-}" ]; then
    lk="$(echo "$key" | tr '[:upper:]' '[:lower:]')"
    safe="${SAFE_CMD[${lk}]:-}"
  fi
  # If still empty, provide a default note block
  if [ -z "${safe:-}" ]; then
    safe_block='echo "'"${key}"' not configured; add commands.conf entry." > "${SAFE_OUTBASE}.txt"'
  else
    # convert placeholders to bash-friendly expansions in the block
    # safe uses "{target}" and "{outfile}" placeholders — preserve them for runtime replacement
    # We'll produce a bash block that expands them
    # Replace double-quotes to avoid breaking here
    safe_block="cmd=\"${safe//\"/\\\"}\""
    safe_block+="
# Expand placeholders
cmd=\$(echo \"\$cmd\" | sed \"s/{target}/\$TARGET/g\" | sed \"s@{outfile}@\$SAFE_OUTBASE@g\" | sed \"s/{threads}/\$THREADS/g\")
printf \"[${key}] Running: %s\\n\" \"\$cmd\" >> \"\$LOGFILE\"
# If the command is commented (starts with #), write a note and skip
if [[ \"\$cmd\" =~ ^[[:space:]]*# ]]; then
  printf \"[${key}] Command is commented (aggressive). Skipping by default.\\n\" >> \"\$LOGFILE\"
else
  if command -v timeout >/dev/null 2>&1 && [ -n \"\\\${${key^^}_TIMEOUT:-}\\\" ]; then
    timeout \"\\\${${key^^}_TIMEOUT}\" bash -c \"\$cmd\" >> \"\$LOGFILE\" 2>&1 || true
  else
    bash -c \"\$cmd\" >> \"\$LOGFILE\" 2>&1 || true
  fi
fi"
  fi

  # Fill template
  content="${SCRIPT_TMPL//\{tool\}/${key}}"
  content="${content//\{cmds\}/${CMDS_CONF}}"
  content="${content//\{safe_block\}/${safe_block}}"
  content="${content//\{DEFAULT_TIMEOUT\}/${DEFAULT_TIMEOUT}}"

  printf "%s\n" "$content" > "${script_name}"
  chmod +x "${script_name}"
  echo "Created: ${script_name}"
done

echo "[✓] All tool wrappers generated in ${TOOLS_DIR}."
echo "Tip: edit ${CMDS_CONF} to customize commands per tool (use the format tool::command)."
