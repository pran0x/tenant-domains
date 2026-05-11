# Tenant Domains

> **Microsoft 365 Tenant Domain Enumerator**  
> A Bash script that discovers all domains associated with a Microsoft 365 tenant — built for fast recon pipeline integration.

---

## ⚠️ Credit & Attribution

This tool is based entirely on the original research and public backend by **Micah Van Deusen**.

| | |
|---|---|
| **Original Author** | Micah Van Deusen |
| **Website** | https://micahvandeusen.com/tools/tenant-domains/ |
| **Public Backend** | `tenant-api.micahvandeusen.com` |

The tenant enumeration technique, backend API, and core concept are all Micah's work. This script is a shell wrapper with bug fixes and terminal color output built on top of his research. All credit for the underlying capability goes to him.

---

## How It Works

1. Sends a request to Microsoft's OpenID configuration endpoint for the target domain:
   ```
   https://login.microsoftonline.com/{domain}/.well-known/openid-configuration
   ```
2. Extracts the **tenant ID** from the `token_endpoint` field in the response.
3. Queries Micah's public backend with that tenant ID:
   ```
   https://tenant-api.micahvandeusen.com/search?tenant_id={tenant_id}
   ```
4. Returns all domains correlated to that Microsoft 365 tenant.

---

## Requirements

- `bash` 4+
- `curl`
- `jq`

---

## Installation

```bash
git clone https://github.com/youruser/tenant-domains
cd tenant-domains
chmod +x tenant-domains.sh
```

---

## Usage

```
USAGE:
  ./tenant-domains.sh [OPTIONS]

OPTIONS:
  -d, --domain <domain>     Search for a specific domain (e.g., hackerone.com)
  -o, --output <file>       Save results to a file (default: stdout)
  -s, --silent              Suppress banner and non-essential output
  -h, --help                Show this help message
```

---

## Examples

### Basic

```bash
# Single domain
./tenant-domains.sh -d hackerone.com

# From stdin
echo hackerone.com | ./tenant-domains.sh

# Silent mode (no banner, just results)
echo hackerone.com | ./tenant-domains.sh -s
```

### Save to File

```bash
./tenant-domains.sh -d hackerone.com -o results.txt
```

### Filter Output

```bash
./tenant-domains.sh -d example.com -s | grep '.com'
./tenant-domains.sh -d example.com -s | grep '.io'
```

---

## Recon Pipeline Integration

The `-s` (silent) flag strips the banner so output is clean plain text, ready to pipe directly into other tools. Color codes are automatically disabled when piping, so all downstream tools receive raw domain names.

```bash
# HTTP probing
./tenant-domains.sh -d example.com -s | httpx -title -status-code -web-server
./tenant-domains.sh -d example.com -s | httpx -screenshot -o screenshots/

# Screenshot tools
./tenant-domains.sh -d example.com -s | eyewitness --web -f -
./tenant-domains.sh -d example.com -s | aquatone -out ./aquatone-report/

# Subdomain enumeration
./tenant-domains.sh -d example.com -s | subfinder -dL -

# Vulnerability scanning
./tenant-domains.sh -d example.com -s | nuclei -l - -t technologies/

# Port scanning
./tenant-domains.sh -d example.com -s | naabu -list - -p 80,443,8080,8443

# Web crawling
./tenant-domains.sh -d example.com -s | katana -list -d 3

# DNS resolution
./tenant-domains.sh -d example.com -s | dnsx -a -resp -o dns-results.txt

# Historical URLs
./tenant-domains.sh -d example.com -s | waybackurls | grep "\.js$"
```

---

## Output

When running interactively in a terminal, discovered domains are printed in **bold cyan**. When piped to another tool or saved to a file, output is plain text with no ANSI codes.

---

## Legal Disclaimer

This tool is intended for **authorized security testing and research only**. Only use it against targets you have explicit permission to test. The authors take no responsibility for misuse.

---

## License

This wrapper script is provided as-is. The underlying research, technique, and backend API belong to [Micah Van Deusen](https://micahvandeusen.com/tools/tenant-domains/) — please respect his work.