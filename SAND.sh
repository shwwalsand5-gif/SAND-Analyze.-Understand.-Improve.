#!/usr/bin/env bash
# ============================================================
# SAND 6.1
# Security Assessment & Network Diagnostics
# Developer: Sanad Ammar Nahi
# School: Qasr Al-Salam School
# ============================================================

set -u
umask 077

VERSION="6.1"
ROOT="$HOME/SAND"

REPORTS="$ROOT/Reports"
LOGS="$ROOT/Logs"
AI_DIR="$ROOT/AI"
CONFIG="$ROOT/Config"
MODULES="$ROOT/Modules"
BACKUPS="$ROOT/Backups"
TEMP="$ROOT/Temp"

# ---------------- COLORS ----------------

RESET='\033[0m'
BOLD='\033[1m'

GREEN='\033[1;32m'
RED='\033[1;31m'
YELLOW='\033[1;33m'
CYAN='\033[1;36m'
BLUE='\033[1;34m'
PURPLE='\033[1;35m'
GRAY='\033[0;90m'
WHITE='\033[1;37m'

say()     { echo -e "${CYAN}[*]${RESET} $*"; }
good()    { echo -e "${GREEN}[+]${RESET} $*"; }
warn()    { echo -e "${YELLOW}[!]${RESET} $*"; }
error()   { echo -e "${RED}[-]${RESET} $*"; }
info()    { echo -e "${BLUE}[i]${RESET} $*"; }
title()   { echo -e "\n${PURPLE}${BOLD}========== $* ==========${RESET}"; }

port_open() {
    echo -e "${GREEN}[ OPEN ]${RESET} $*"
}

port_closed() {
    echo -e "${RED}[ CLOSED ]${RESET} $*"
}

port_filtered() {
    echo -e "${YELLOW}[ FILTERED ]${RESET} $*"
}

# ---------------- BANNER ----------------

banner() {
    clear                                                                                                                                                 echo -e "${GREEN}"                                                                                                                                    cat <<'EOF'
   ███████╗ █████╗ ███╗   ██╗██████╗                                                                                                                     ██╔════╝██╔══██╗████╗  ██║██╔══██╗                                                                                                                    ███████╗███████║██╔██╗ ██║██║  ██║
   ╚════██║██╔══██║██║╚██╗██║██║  ██║
   ███████║██║  ██║██║ ╚████║██████╔╝
   ╚══════╝╚═╝  ╚═╝╚═╝  ╚═══╝╚═════╝
EOF
    echo -e "${RESET}"
    echo " Security Assessment & Network Diagnostics"
    echo " Version: $VERSION"
    echo " Developer: Sanad Ammar Nahi"
    echo " School: Qasr Al-Salam School"
    echo "================================================"
}

# ---------------- FILE MANAGER ----------------

create_dir_if_missing() {
    if [ ! -d "$1" ]; then
        mkdir -p "$1"
        good "Created directory: $1"
    else
        info "Directory exists: $1"
    fi
}

create_file_if_missing() {
    local file="$1"
    local content="$2"

    if [ ! -f "$file" ]; then
        printf '%s\n' "$content" > "$file"
        good "Created file: $file"
    else
        info "File exists, preserved: $file"
    fi
}

initialize_files() {
    title "WORKSPACE INITIALIZATION"

    create_dir_if_missing "$ROOT"
    create_dir_if_missing "$REPORTS"
    create_dir_if_missing "$LOGS"
    create_dir_if_missing "$AI_DIR"
    create_dir_if_missing "$CONFIG"
    create_dir_if_missing "$MODULES"
    create_dir_if_missing "$BACKUPS"
    create_dir_if_missing "$TEMP"

    create_file_if_missing \
        "$CONFIG/settings.conf" \
        'LANGUAGE=EN
REPORT_LANGUAGE=AR
COLOR_MODE=ON
SAFE_MODE=ON
AI_ENABLED=ON'

    create_file_if_missing \
        "$AI_DIR/evolution.log" \
        'SAND AI EVOLUTION PROPOSALS'

    create_file_if_missing \
        "$LOGS/activity.log" \
        'SAND ACTIVITY LOG'

    create_file_if_missing \
        "$ROOT/README.txt" \
        'SAND Security Assessment Tool
Developer: Sanad Ammar Nahi
School: Qasr Al-Salam School
Reports: Reports/
AI: AI/
Logs: Logs/
Modules: Modules/
Config: Config/
Backups: Backups/
Only assess systems you own or are authorized to test.'

    good "Workspace ready."
}

# ---------------- DEPENDENCIES ----------------

install_dependencies() {
    title "DEPENDENCY CHECK"
local missing=()
    local tools=(curl jq openssl nmap)

    for tool in "${tools[@]}"; do
        if ! command -v "$tool" >/dev/null 2>&1; then
            missing+=("$tool")
            warn "Missing: $tool"
        else
            good "Available: $tool"
        fi
    done

    if [ "${#missing[@]}" -eq 0 ]; then
        good "All dependencies are installed."
        return
    fi

    read -rp "Install missing packages? (y/N): " answer
    [[ "$answer" =~ ^[Yy]$ ]] || {
        error "Required packages are missing."
        exit 1
    }

    if command -v pkg >/dev/null 2>&1; then
        pkg update -y
        pkg install -y "${missing[@]}"
    elif command -v apt-get >/dev/null 2>&1; then
        sudo apt-get update
        sudo apt-get install -y "${missing[@]}"
    elif command -v dnf >/dev/null 2>&1; then
        sudo dnf install -y "${missing[@]}"
    elif command -v pacman >/dev/null 2>&1; then
        sudo pacman -Sy --noconfirm "${missing[@]}"
    else
        error "Unsupported package manager."
        exit 1
    fi

    for tool in "${tools[@]}"; do
        command -v "$tool" >/dev/null 2>&1 || {
            error "Installation incomplete: $tool"
            exit 1
        }
    done

    good "Dependencies installed."
}

# ---------------- REPORT ----------------

DATE_ID="$(date '+%Y%m%d_%H%M%S')"
REPORT="$REPORTS/SAND_Report_$DATE_ID.txt"
RAW="$TEMP/raw_$DATE_ID.txt"
HEADERS="$TEMP/headers_$DATE_ID.txt"
AI_OUTPUT="$AI_DIR/analysis_$DATE_ID.txt"

report() {
    printf '%s\n' "$*" >> "$REPORT"
}

section() {
    title "$1"
    report ""
    report "========== $1 =========="
}

start_report() {
    cat > "$REPORT" <<EOF
==================================================
             SAND SECURITY REPORT
==================================================
الإصدار: $VERSION
المطور: Sanad Ammar Nahi
المدرسة: Qasr Al-Salam School
التاريخ: $(date)
==================================================

EOF
}

# ---------------- TARGET VALIDATION ----------------

DOMAIN=""

validate_target() {
    local value="$1"

    value="${value#https://}"
    value="${value#http://}"
    value="${value%%/*}"
    value="${value%%\?*}"
    value="${value%%#*}"
    value="${value%%:*}"

    [[ "$value" =~ ^[A-Za-z0-9.-]+$ ]] || return 1
    [[ "$value" == *.* ]] || return 1
    [[ "$value" != .* ]] || return 1
    [[ "$value" != *..* ]] || return 1

    DOMAIN="$value"
    return 0
}

# ---------------- DNS SCAN ----------------

dns_scan() {
    section "DNS ANALYSIS"

    say "Resolving target..."

    if command -v getent >/dev/null 2>&1; then
        getent ahosts "$DOMAIN" > "$RAW" 2>&1 || true
    elif command -v nslookup >/dev/null 2>&1; then
        nslookup "$DOMAIN" > "$RAW" 2>&1 || true
    else
        error "No DNS lookup utility found."
        return
    fi

    if [ -s "$RAW" ]; then
        cat "$RAW"
        report "نتائج DNS:"
        cat "$RAW" >> "$REPORT"
        good "DNS lookup completed."
    else
        warn "No DNS results."
        report "لم يتم الحصول على نتائج DNS."
    fi
}

# ---------------- PORT SCAN ----------------

port_scan() {
    section "COMMON TCP PORTS"

    say "Scanning common TCP ports."
    say "This scan is limited to common ports."

    if nmap -sT -F --host-timeout 60s "$DOMAIN" -oN "$RAW" >/dev/null 2>&1; then
        while IFS= read -r line; do
            if [[ "$line" == *"/tcp"* ]]; then
                if [[ "$line" == *" open "* ]]; then
                    port_open "$line"
                elif [[ "$line" == *" closed "* ]]; then
                    port_closed "$line"
                elif [[ "$line" == *" filtered "* ]]; then
                    port_filtered "$line"
                else
                    info "$line"
                fi
            fi
        done < "$RAW"

        report "نتائج فحص المنافذ:"
        cat "$RAW" >> "$REPORT"
    else
        warn "Nmap scan did not complete."
        report "لم يكتمل فحص المنافذ."
    fi
}

# ---------------- HTTP SCAN ----------------

STOP_WEB=0

http_scan() {
    section "HTTP RESPONSE"

    local url="https://$DOMAIN"
    local status

    say "Checking HTTPS."

    status="$(curl -sS \
        --connect-timeout 8 \
        --max-time 15 \
        -D "$HEADERS" \
        -o /dev/null \
        -w '%{http_code}' \
        "$url" 2>/dev/null || true)"

    if [[ ! "$status" =~ ^[0-9]{3}$ ]] || [ "$status" = "000" ]; then
        warn "HTTPS unavailable. Trying HTTP once."
        url="http://$DOMAIN"

        status="$(curl -sS \
            --connect-timeout 8 \
            --max-time 15 \
            -D "$HEADERS" \
            -o /dev/null \
            -w '%{http_code}' \
            "$url" 2>/dev/null || true)"
    fi

    echo "HTTP status: ${status:-unknown}"
    report "عنوان الموقع: $url"
    report "رمز استجابة HTTP: ${status:-unknown}"

    if [ "$status" = "403" ] || [ "$status" = "429" ]; then
        warn "HTTP $status received. Stopping additional web requests."
        STOP_WEB=1
        report "تم إيقاف طلبات الويب الإضافية بسبب رمز $status."
        return
    fi

    if [ -s "$HEADERS" ]; then
        report "ترويسات HTTP:"
        cat "$HEADERS" >> "$REPORT"
    fi

    for header in \
        strict-transport-security \
        content-security-policy \
        x-content-type-options \
        x-frame-options \
        referrer-policy
    do
        if [ -s "$HEADERS" ] &&
           ! grep -qi "^$header:" "$HEADERS"; then
            warn "Header not observed: $header"
            report "ملاحظة: لم يتم رصد الترويسة $header."
        fi
    done

    good "HTTP inspection completed."
}

# ---------------- TLS SCAN ----------------

tls_scan() {
    section "TLS CERTIFICATE"

    local cert="$TEMP/cert_$DATE_ID.txt"

    timeout 12 openssl s_client \
        -connect "$DOMAIN:443" \
        -servername "$DOMAIN" \
  openssl x509 -noout -subject -issuer -dates \
        > "$cert" 2>/dev/null || true

    if [ -s "$cert" ]; then
        cat "$cert"
        report "معلومات شهادة TLS:"
        cat "$cert" >> "$REPORT"
    else
        warn "TLS certificate information unavailable."
        report "تعذر الحصول على معلومات شهادة TLS."
    fi
}

# ---------------- HEALTH MONITOR ----------------

health_monitor() {
    section "SERVICE HEALTH MONITOR"

    echo "Low-rate availability monitoring only."
    echo "No denial-of-service traffic is generated."

    read -rp "Monitoring duration in minutes (1-10): " duration
    [[ "$duration" =~ ^[0-9]+$ ]] || duration=1
    (( duration >= 1 && duration <= 10 )) || duration=1

    local end=$((SECONDS + duration * 60))
    local count=0
    local success=0
    local failures=0

    while (( SECONDS < end )); do
        count=$((count + 1))

        local code
        code="$(curl -sS \
            --connect-timeout 5 \
            --max-time 8 \
            -o /dev/null \
            -w '%{http_code}' \
            "https://$DOMAIN" 2>/dev/null || true)"

        if [[ "$code" =~ ^[23][0-9][0-9]$ ]]; then
            success=$((success + 1))
            good "Check $count: HTTP $code"
        else
            failures=$((failures + 1))
            warn "Check $count: unavailable ($code)"
        fi

        report "قياس $count: HTTP ${code:-غير متاح}"
        sleep 15
    done

    report "عدد القياسات: $count"
    report "الاستجابات الناجحة: $success"
    report "الاستجابات غير الناجحة: $failures"
}

# ---------------- AI ANALYSIS ----------------

ai_analyze() {
    section "SAND AI ANALYSIS"

    if [ -z "${SAND_AI_API_KEY:-}" ]; then
        warn "API key not configured. AI skipped."
        report "لم يتم إعداد مفتاح الذكاء الاصطناعي."
        return
    fi

    if [ -z "${SAND_AI_MODEL:-}" ]; then
        warn "AI model not configured."
        return
    fi

    read -rp "Send this report to OpenAI for analysis? (y/N): " consent
    [[ "$consent" =~ ^[Yy]$ ]] || return

    local system_prompt
    local user_prompt
    local payload
    local response
    local code
    local analysis

    system_prompt='أنت محلل أمني دفاعي.
حلل الأدلة الموجودة فقط.
لا تخترع نتائج أو ثغرات أو CVE.
افصل النتائج المؤكدة عن المحتملة.
اذكر مستوى الثقة والخطورة والتوصيات.
لا تقدم تعليمات استغلال أو تجاوز حماية.
اقترح تحسينات دفاعية لأداة SAND.
كل تعديل مقترح يحتاج مراجعة واختبارات بشرية.
أجب باللغة العربية.'

    user_prompt="حلل التقرير التالي بالتفصيل، ثم أعطني:
1. ملخصاً تنفيذياً.
2. الأدلة والنتائج المؤكدة.
3. المؤشرات المحتملة.
4. مستوى الثقة والخطورة.
5. التوصيات الدفاعية.
6. مقترحات تطوير SAND.

التقرير:
$(tail -c 25000 "$REPORT")"

    payload="$(jq -n \
        --arg model "$SAND_AI_MODEL" \
        --arg system "$system_prompt" \
        --arg user "$user_prompt" \
        '{
          model:$model,
          store:false,
          input:[
            {role:"system",content:$system},
            {role:"user",content:$user}
          ]
        }')" || return

    say "Requesting AI analysis..."

    response="$(curl -sS \
        --connect-timeout 15 \
        --max-time 120 \
        -w '\n%{http_code}' \
        -H "Content-Type: application/json" \
        -H "Authorization: Bearer $SAND_AI_API_KEY" \
        -d "$payload" \
        https://api.openai.com/v1/responses 2>/dev/null)" || {
            error "AI request failed."
            return
        }

    code="$(printf '%s' "$response" | tail -n 1)"
    response="$(printf '%s' "$response" | sed '$d')"

    if [ "$code" != "200" ]; then
        error "AI returned HTTP $code."
        return
    fi

    analysis="$(printf '%s' "$response" | jq -r '
        [.output[]?.content[]? |
         select(.type=="output_text") | .text] |
        join("\n")
    ' 2>/dev/null)"

    if [ -z "$analysis" ] || [ "$analysis" = "null" ]; then
  error "Could not extract AI output."
        return
    fi

    printf '%s\n' "$analysis" > "$AI_OUTPUT"

    report ""
    report "========== تحليل الذكاء الاصطناعي =========="
    cat "$AI_OUTPUT" >> "$REPORT"

    cat "$AI_OUTPUT"
    good "AI analysis saved."
}

# ---------------- EVOLUTION LOG ----------------

evolution_log() {
    section "SAND EVOLUTION"

    if [ ! -s "$AI_OUTPUT" ]; then
        warn "No AI proposal file available."
        return
    fi

    {
        echo
        echo "============================================"
        echo "Date: $(date)"
        echo "Status: PROPOSED - REVIEW REQUIRED"
        echo "============================================"
        cat "$AI_OUTPUT"
    } >> "$AI_DIR/evolution.log"

    good "+ [AI PROPOSAL] Improvement ideas recorded."
    good "+ [SAFE MODE] No automatic code modification."
    good "+ [HUMAN REVIEW] Required before implementation."
}

# ---------------- CLEANUP ----------------

cleanup_temp() {
    rm -f "$RAW" "$HEADERS"
    good "Temporary scan files cleaned."
}

# ---------------- MAIN ----------------

main() {
    banner
    initialize_files
    install_dependencies

    echo
    warn "Only assess systems you own or have permission to test."
    read -rp "Target domain: " input

    if ! validate_target "$input"; then
        error "Invalid domain."
        exit 1
    fi

    good "Target: $DOMAIN"

    read -rp "Start assessment? (y/N): " confirm
    [[ "$confirm" =~ ^[Yy]$ ]] || exit 0

    start_report
    report "النطاق المستهدف: $DOMAIN"

    dns_scan
    port_scan
    http_scan

    if [ "$STOP_WEB" -eq 0 ]; then
        tls_scan
    fi

    read -rp "Start low-rate health monitoring? (y/N): " monitor
    if [[ "$monitor" =~ ^[Yy]$ ]]; then
        health_monitor
    fi

    ai_analyze
    evolution_log

    report ""
    report "انتهى الفحص: $(date)"
    report "ملاحظة: النتائج لا تثبت وجود ثغرة دون تحقق مستقل."

    cleanup_temp

    title "FINAL RESULT"
    good "Assessment completed."
    good "Arabic report:"
    echo "$REPORT"
    good "SAND workspace:"
    echo "$ROOT"
}

main "$@"
