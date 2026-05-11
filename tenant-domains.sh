#!/usr/bin/env bash

# Based on an awesome project from Micah Van Deusen
# <https://micahvandeusen.com/tools/tenant-domains/>

banner() {
    cat <<'EOF'

  ████████╗███████╗███╗   ██╗ █████╗ ███╗   ██╗████████╗
  ╚══██╔══╝██╔════╝████╗  ██║██╔══██╗████╗  ██║╚══██╔══╝
     ██║   █████╗  ██╔██╗ ██║███████║██╔██╗ ██║   ██║
     ██║   ██╔══╝  ██║╚██╗██║██╔══██║██║╚██╗██║   ██║
     ██║   ███████╗██║ ╚████║██║  ██║██║ ╚████║   ██║
     ╚═╝   ╚══════╝╚═╝  ╚═══╝╚═╝  ╚═╝╚═╝  ╚═══╝   ╚═╝

  ██████╗  ██████╗ ███╗   ███╗ █████╗ ██╗███╗   ██╗███████╗
  ██╔══██╗██╔═══██╗████╗ ████║██╔══██╗██║████╗  ██║██╔════╝
  ██║  ██║██║   ██║██╔████╔██║███████║██║██╔██╗ ██║███████╗
  ██║  ██║██║   ██║██║╚██╔╝██║██╔══██║██║██║╚██╗██║╚════██║
  ██████╔╝╚██████╔╝██║ ╚═╝ ██║██║  ██║██║██║ ╚████║███████║
  ╚═════╝  ╚═════╝ ╚═╝     ╚═╝╚═╝  ╚═╝╚═╝╚═╝  ╚═══╝╚══════╝

  ════════════════════════════════════════════════════════════
   Microsoft 365 Tenant Domain Enumerator
   Original Author : Micah Van Deusen
   Website         : https://micahvandeusen.com/tools/tenant-domains/
   Public Backend  : tenant-api.micahvandeusen.com
  ════════════════════════════════════════════════════════════
   Recon Workflow Examples:
     tenant-domains.sh -d example.com -s | httpx -title -status-code
     tenant-domains.sh -d example.com -s | httpx -screenshot
     tenant-domains.sh -d example.com -s | eyewitness --web -f -
     tenant-domains.sh -d example.com -s | subfinder -dL -
     tenant-domains.sh -d example.com -s | nuclei -l -
     tenant-domains.sh -d example.com -s | naabu -list -
     tenant-domains.sh -d example.com -s | katana -list
     tenant-domains.sh -d example.com -s | aquatone
     tenant-domains.sh -d example.com -s | dnsx -a -resp
     tenant-domains.sh -d example.com -s | waybackurls
     tenant-domains.sh -d example.com -s | grep ".com" > results.txt
  ════════════════════════════════════════════════════════════
EOF
}

# ─── Colors ──────────────────────────────────────────────────────────────────
# Only emit color codes when stdout is a real terminal (not a pipe or file).
# This keeps piped output (httpx, subfinder, nuclei, etc.) clean/plain text.

if [[ -t 1 ]]; then
    C_RESET='\033[0m'
    C_BOLD='\033[1m'
    C_CYAN='\033[38;5;51m'

    colorize_domain() {
        printf "${C_BOLD}${C_CYAN}%s${C_RESET}\n" "$1"
    }
else
    C_RESET=''
    C_BOLD=''
    colorize_domain() { printf '%s\n' "$1"; }
fi

show_help() {
    cat <<EOF

  USAGE:
    $0 [OPTIONS]

  OPTIONS:
    -d, --domain <domain>     Search for a specific domain (e.g., hackerone.com)
    -o, --output <file>       Save results to a file (default: stdout)
    -s, --silent              Suppress banner and non-essential output
    -h, --help                Show this help message

  ────────────────────────────────────────────────────────────
  EXAMPLES:
    Basic usage:
      $0 --domain hackerone.com
      echo hackerone.com | $0
      echo hackerone.com | $0 -s

    Save to file:
      $0 --domain hackerone.com --output ./results.txt

    Filter results:
      $0 -d example.com -s | grep '.com'
      $0 -d example.com -s | grep '.io'

    Pipeline with recon tools:
      $0 -d example.com -s | httpx -title -status-code -web-server
      $0 -d example.com -s | httpx -screenshot -o screenshots/
      $0 -d example.com -s | eyewitness --web -f -
      $0 -d example.com -s | subfinder -dL -
      $0 -d example.com -s | nuclei -l - -t technologies/
      $0 -d example.com -s | naabu -list - -p 80,443,8080,8443
      $0 -d example.com -s | katana -list -d 3
      $0 -d example.com -s | dnsx -a -resp -o dns-results.txt
      $0 -d example.com -s | waybackurls | grep "\\.js$"
      $0 -d example.com -s | aquatone -out ./aquatone-report/

  ────────────────────────────────────────────────────────────
  HOW IT WORKS:
    1. Resolves the Microsoft 365 tenant ID for the given domain via:
       https://login.microsoftonline.com/{domain}/.well-known/openid-configuration
    2. Queries Micah's public backend for all domains in that tenant:
       https://tenant-api.micahvandeusen.com/search?tenant_id={tenant_id}
    3. Returns all correlated domains within the same Microsoft 365 tenant.

  CREDIT:
    Original research & backend by Micah Van Deusen
    https://micahvandeusen.com/tools/tenant-domains/
  ────────────────────────────────────────────────────────────

EOF
}

domain_search() {
    local domain_req="$1"
    local silent_mode="$2"

    if [[ "$silent_mode" = false ]]; then
        echo "[*] Searching for domain: $domain_req" >&2
    fi

    local msc_response
    msc_response=$(curl -fsL \
        "https://login.microsoftonline.com/$domain_req/.well-known/openid-configuration" \
        -H "user-agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/139.0.0.0 Safari/537.36")

    if [[ $? -ne 0 || -z "$msc_response" || "$msc_response" == "[]" ]]; then
        if [[ "$silent_mode" = false ]]; then
            echo "[-] Failed to resolve tenant ID for: $domain_req" >&2
        fi
        return
    fi

    local tenant_id
    tenant_id=$(echo "$msc_response" | jq -r '.token_endpoint' | cut -d'/' -f4)

    if [[ -z "$tenant_id" || "$tenant_id" == "null" ]]; then
        if [[ "$silent_mode" = false ]]; then
            echo "[-] Could not extract tenant ID for: $domain_req" >&2
        fi
        return
    fi

    if [[ "$silent_mode" = false ]]; then
        echo "[*] Tenant ID resolved: $tenant_id" >&2
        echo "[*] Querying backend for associated domains..." >&2
    fi

    # Rate-limit politely to avoid hammering the backend
    sleep $(awk 'BEGIN{srand(); print 1 + rand() * 10}')

    local response
    response=$(curl -fsL \
        "https://tenant-api.micahvandeusen.com/search?tenant_id=$tenant_id" \
        -H "user-agent: Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/139.0.0.0 Safari/537.36")

    if [[ $? -ne 0 || -z "$response" ]]; then
        if [[ "$silent_mode" = false ]]; then
            echo "[-] Backend query failed or returned empty response." >&2
        fi
        return
    fi

    local domains
    domains=$(echo "$response" | jq -r '.domains[]')

    echo "$domains"
}

parse_script() {
    local found=0

    run_search() {
        local result
        result=$(domain_search "$1" "$SILENT_MODE")
        if [[ -n "$result" ]]; then
            found=1
            if [[ -n "$OUTPUT_FILE" ]]; then
                # Plain text to file — no ANSI codes
                echo "$result" >> "$OUTPUT_FILE"
            else
                # Colorize domain line individually
                while IFS= read -r d; do
                    colorize_domain "$d"
                done <<< "$result"
            fi
        fi
    }

    if [[ -n "$DOMAIN_SEARCH" ]]; then
        run_search "$DOMAIN_SEARCH"
    fi

    if [[ ! -t 0 ]]; then
        while read -r domain; do
            if [[ -n "$domain" ]]; then
                run_search "$domain"
            fi
        done
    fi

    if [[ "$found" -eq 0 ]]; then
        if [[ "$SILENT_MODE" = false ]]; then
            echo "[-] No results found." >&2
        fi
        exit 1
    fi

    if [[ -n "$OUTPUT_FILE" && "$SILENT_MODE" = false ]]; then
        printf "[+] Total domains found : %s\n" "$(wc -l < "$OUTPUT_FILE" | tr -d ' ')" >&2
        printf "[+] Results saved to    : %s\n" "$OUTPUT_FILE" >&2
    fi
}
DOMAIN_SEARCH=""
OUTPUT_FILE=""
SILENT_MODE=false

# Show help if no args and no stdin
if [[ "$#" -eq 0 && -t 0 ]]; then
    show_help
    exit 0
fi

while [[ "$#" -gt 0 ]]; do
    case "$1" in
    -h | --help)
        show_help
        exit 0
        ;;
    -s | --silent)
        SILENT_MODE=true
        ;;
    -d | --domain)
        if [[ -n "$2" && ! "$2" =~ ^- ]]; then
            DOMAIN_SEARCH="$2"
            shift
        else
            echo "Error: Missing argument for $1" >&2
            exit 1
        fi
        ;;
    -o | --output)
        if [[ -n "$2" && ! "$2" =~ ^- ]]; then
            OUTPUT_FILE="$2"
            shift
        else
            echo "Error: Missing argument for $1" >&2
            exit 1
        fi
        ;;
    *)
        echo "Error: Unknown parameter: $1" >&2
        show_help
        exit 1
        ;;
    esac
    shift
done
if [[ "$SILENT_MODE" = false ]]; then
    banner >&2
fi
if [[ -z "$DOMAIN_SEARCH" && -t 0 ]]; then
    show_help
    exit 0
fi
if [[ -n "$OUTPUT_FILE" ]]; then
    output_dir=$(dirname "$OUTPUT_FILE")
    mkdir -p "$output_dir"
    if [[ ! -d "$output_dir" ]]; then
        echo "Error: Could not create output directory for: $OUTPUT_FILE" >&2
        exit 1
    fi
    # Truncate/create the file before appending results
    > "$OUTPUT_FILE"
fi
parse_script