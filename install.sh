#!/bin/sh
set -eu

API_BASE="https://jrcn.jrjn.org"
INSTALL_CODE="${JRCN_CODE:-}"

while [ "$#" -gt 0 ]; do
    case "$1" in
        --code|-c)
            shift
            INSTALL_CODE="${1:-}"
            ;;
        --code=*)
            INSTALL_CODE="${1#*=}"
            ;;
    esac
    shift || true
done

echo "================================================================"
echo "  JRCN Enterprise v4.0 — Secure Hardware-Verified Installer"
echo "================================================================"

# 1. Strict Local Hardware & OS Auto-Detection (blocks desktop Linux & VMs before contacting server)
if [ ! -f /etc/openwrt_release ] || [ ! -f /tmp/sysinfo/board_name ]; then
    echo "[ERROR] Unsupported device. Genuine OpenWrt or ImmortalWrt router hardware required."
    exit 1
fi
if ! command -v uci >/dev/null 2>&1 || ! command -v ubus >/dev/null 2>&1; then
    echo "[ERROR] OpenWrt UCI/UBUS subsystem not detected. Aborting."
    exit 1
fi
if ! command -v nft >/dev/null 2>&1; then
    echo "[ERROR] nftables (fw4) is required. Please upgrade to OpenWrt 25.12.6+."
    exit 1
fi

OS_ID=$(grep -iE '^DISTRIB_ID=' /etc/openwrt_release | cut -d"'" -f2 | cut -d'"' -f2 | tr 'A-Z' 'a-z')
OS_REL=$(grep -iE '^DISTRIB_RELEASE=' /etc/openwrt_release | cut -d"'" -f2 | cut -d'"' -f2)
OS_ARCH=$(grep -iE '^DISTRIB_ARCH=' /etc/openwrt_release | cut -d"'" -f2 | cut -d'"' -f2)
[ -z "$OS_ID" ] && OS_ID="openwrt"
[ -z "$OS_REL" ] && OS_REL="unknown"
[ -z "$OS_ARCH" ] && OS_ARCH="$(uname -m 2>/dev/null || echo unknown)"

BOARD=$(tr -d '\r\n' < /tmp/sysinfo/board_name 2>/dev/null || echo "")
MODEL=$(tr -d '\r\n' < /tmp/sysinfo/model 2>/dev/null || echo "$BOARD")
MEM_KB=$(awk '/^MemTotal:/{print $2; exit}' /proc/meminfo 2>/dev/null || echo "0")
OVL_KB=$(df -k /overlay 2>/dev/null | awk 'NR==2{print $4}')
[ -z "$OVL_KB" ] && OVL_KB=$(df -k / 2>/dev/null | awk 'NR==2{print $4}')
[ -z "$OVL_KB" ] && OVL_KB="0"

PKG_MGR="none"
if command -v apk >/dev/null 2>&1; then
    PKG_MGR="apk"
elif command -v opkg >/dev/null 2>&1; then
    PKG_MGR="opkg"
fi

# Collect real hardware MACs (exclude loopback/empty/known VM OUI prefixes)
ALL_MACS=""
PRIMARY_MAC=""
for af in /sys/class/net/*/address; do
    [ -f "$af" ] || continue
    IFNAME=$(basename "$(dirname "$af")")
    case "$IFNAME" in lo|gre*|sit*|tun*|wg*|ifb*) continue ;; esac
    M=$(tr 'A-Z' 'a-z' < "$af" | tr -d ' \r\n')
    case "$M" in
        ""|"00:00:00:00:00:00"|00:05:69:*|00:0c:29:*|00:50:56:*|08:00:27:*|52:54:00:*|02:42:ac:*)
            continue
            ;;
    esac
    if [ -z "$PRIMARY_MAC" ] && [ "$IFNAME" = "eth0" ]; then PRIMARY_MAC="$M"; fi
    case ",$ALL_MACS," in
        *,"$M",*) ;;
        *) ALL_MACS="${ALL_MACS:+${ALL_MACS},}${M}" ;;
    esac
done
[ -z "$PRIMARY_MAC" ] && PRIMARY_MAC=$(printf '%s' "$ALL_MACS" | cut -d',' -f1)

if [ -z "$BOARD" ] || [ -z "$PRIMARY_MAC" ]; then
    echo "[ERROR] Could not verify router hardware identity (board_name or hardware MAC missing)."
    exit 1
fi
if [ "$MEM_KB" -lt 55000 ]; then
    echo "[ERROR] Insufficient RAM (${MEM_KB} KB). Minimum 64 MB RAM required."
    exit 1
fi
if [ "$OVL_KB" -lt 4500 ]; then
    echo "[ERROR] Insufficient /overlay flash space (${OVL_KB} KB free). Minimum 5 MB free required."
    exit 1
fi

echo "  Detected Hardware : ${MODEL} (${BOARD})"
echo "  Firmware / Arch   : ${OS_ID} ${OS_REL} (${OS_ARCH}) [${PKG_MGR}]"
echo "  Memory / Flash    : $((MEM_KB / 1024)) MB RAM | $((OVL_KB / 1024)) MB Overlay Free"
echo "  Primary HW MAC    : ${PRIMARY_MAC}"

case "$OS_REL" in
    23.*|24.*)
        echo "[WARNING] OpenWrt ${OS_REL} is End-of-Life. Upgrading to OpenWrt 25.12.6+ is strongly recommended."
        ;;
esac

# Require strict TLS client (TLS certificate verification strictly enforced)
HTTP_TOOL=""
if command -v curl >/dev/null 2>&1; then
    HTTP_TOOL="curl"
elif command -v uclient-fetch >/dev/null 2>&1; then
    HTTP_TOOL="uclient-fetch"
elif command -v wget >/dev/null 2>&1; then
    HTTP_TOOL="wget"
else
    echo "[ERROR] Neither curl, uclient-fetch, nor wget found."
    exit 1
fi

# Strict HTTPS POST helper (verifies TLS certificate chain; never disables verification)
http_post_form() {
    _url="$1"
    _body="$2"
    _out="$3"
    if [ "$HTTP_TOOL" = "curl" ]; then
        curl -fsS --connect-timeout 10 --max-time 30 \
            -A "JRCN-Provision/4.0 (${OS_ID}; ${OS_REL})" \
            -H "Content-Type: application/x-www-form-urlencoded" \
            --data "$_body" -o "$_out" "$_url"
    elif [ "$HTTP_TOOL" = "uclient-fetch" ]; then
        uclient-fetch -q -T 30 \
            -U "JRCN-Provision/4.0 (${OS_ID}; ${OS_REL})" \
            --header="Content-Type: application/x-www-form-urlencoded" \
            --post-data="$_body" -O "$_out" "$_url"
    else
        wget -q -T 30 \
            -U "JRCN-Provision/4.0 (${OS_ID}; ${OS_REL})" \
            --header="Content-Type: application/x-www-form-urlencoded" \
            --post-data="$_body" -O "$_out" "$_url"
    fi
}

url_enc() {
    printf '%s' "$1" | sed \
        -e 's/%/%25/g' -e 's/ /%20/g' -e 's/&/%26/g' \
        -e 's/=/%3D/g' -e 's/+/%2B/g' -e 's/?/%3F/g' \
        -e 's/#/%23/g' -e 's/:/%3A/g' -e 's/,/%2C/g'
}

kv_get() {
    grep "^${2}=" "$1" 2>/dev/null | head -n 1 | cut -d'=' -f2- | tr -d '\r'
}

# Optional interactive 1-time code prompt when running in an interactive terminal
if [ -z "$INSTALL_CODE" ] && [ -r /dev/tty ]; then
    printf "\nEnter 1-Time Install Code (e.g. JRCN-XXXX-XXXX) or press ENTER for 6-digit Pairing Code: " > /dev/tty
    IFS= read -r INSTALL_CODE < /dev/tty || true
fi

TMP_RESP="/tmp/jrcn_prov_resp.txt"
TMP_S2="/tmp/jrcn_stage2.sh"
rm -f "$TMP_RESP" "$TMP_S2"

POST_INIT="os=$(url_enc "$OS_ID")&release=$(url_enc "$OS_REL")&arch=$(url_enc "$OS_ARCH")&pkg_mgr=$(url_enc "$PKG_MGR")&board=$(url_enc "$BOARD")&model=$(url_enc "$MODEL")&primary_mac=$(url_enc "$PRIMARY_MAC")&macs=$(url_enc "$ALL_MACS")&mem_kb=${MEM_KB}&overlay_kb=${OVL_KB}&install_code=$(url_enc "$INSTALL_CODE")"

echo ""
echo "[1/3] Registering hardware fingerprint with ${API_BASE} (strict HTTPS)..."
if ! http_post_form "${API_BASE}/api/provision/init" "$POST_INIT" "$TMP_RESP"; then
    echo "[ERROR] HTTPS connection to ${API_BASE} failed (verify internet & ca-bundle)."
    rm -f "$TMP_RESP"
    exit 1
fi

OK_VAL=$(kv_get "$TMP_RESP" "OK")
STATUS=$(kv_get "$TMP_RESP" "STATUS")
ERR_MSG=$(kv_get "$TMP_RESP" "ERROR")
if [ "$OK_VAL" != "1" ]; then
    echo "[DENIED] ${ERR_MSG:-Provisioning request rejected by server.}"
    rm -f "$TMP_RESP"
    exit 1
fi

SESSION_ID=$(kv_get "$TMP_RESP" "SESSION_ID")
PAIR_CODE=$(kv_get "$TMP_RESP" "PAIR_CODE")
NODE_ID=$(kv_get "$TMP_RESP" "NODE_ID")
DEVICE_TOKEN=$(kv_get "$TMP_RESP" "DEVICE_TOKEN")
STAGE2_SHA=$(kv_get "$TMP_RESP" "STAGE2_SHA256")

# 2. If not pre-authorized via 1-Time Install Code, wait for 6-digit Pairing Approval
if [ "$STATUS" = "pending" ]; then
    echo ""
    echo "================================================================"
    echo "  DEVICE AUTHORIZATION REQUIRED"
    echo "  Pairing Code :  ${PAIR_CODE}"
    echo "  Approve at   :  ${API_BASE}/dashboard  (or /skt12j/routers)"
    echo "================================================================"
    echo "Waiting for approval (expires in 10 minutes)..."

    WAITED=0
    while [ "$WAITED" -lt 600 ]; do
        sleep 5
        WAITED=$((WAITED + 5))
        POLL_BODY="session_id=$(url_enc "$SESSION_ID")&primary_mac=$(url_enc "$PRIMARY_MAC")&board=$(url_enc "$BOARD")"
        if http_post_form "${API_BASE}/api/provision/poll" "$POLL_BODY" "$TMP_RESP"; then
            STATUS=$(kv_get "$TMP_RESP" "STATUS")
            if [ "$STATUS" = "approved" ]; then
                NODE_ID=$(kv_get "$TMP_RESP" "NODE_ID")
                DEVICE_TOKEN=$(kv_get "$TMP_RESP" "DEVICE_TOKEN")
                STAGE2_SHA=$(kv_get "$TMP_RESP" "STAGE2_SHA256")
                echo "[APPROVED] Router authorized! Assigned Node ID: ${NODE_ID}"
                break
            elif [ "$STATUS" = "rejected" ] || [ "$STATUS" = "expired" ]; then
                echo "[DENIED] Pairing request ${STATUS}."
                rm -f "$TMP_RESP"
                exit 1
            fi
        fi
    done

    if [ "$STATUS" != "approved" ]; then
        echo "[TIMEOUT] Pairing code expired before approval."
        rm -f "$TMP_RESP"
        exit 1
    fi
else
    echo "[AUTHORIZED] 1-Time Install Code verified! Assigned Node ID: ${NODE_ID}"
fi

# 3. Download Stage-2 Bootstrap Script & Verify SHA-256 Checksum Before Execution
echo "[2/3] Downloading verified Stage-2 installer..."
S2_BODY="session_id=$(url_enc "$SESSION_ID")&node_id=$(url_enc "$NODE_ID")&device_token=$(url_enc "$DEVICE_TOKEN")&primary_mac=$(url_enc "$PRIMARY_MAC")&board=$(url_enc "$BOARD")"
if ! http_post_form "${API_BASE}/api/provision/stage2" "$S2_BODY" "$TMP_S2"; then
    echo "[ERROR] Failed to download Stage-2 installer."
    rm -f "$TMP_RESP" "$TMP_S2"
    exit 1
fi

ACTUAL_SHA=$(sha256sum "$TMP_S2" 2>/dev/null | awk '{print $1}')
if [ -z "$STAGE2_SHA" ] || [ "$ACTUAL_SHA" != "$STAGE2_SHA" ]; then
    echo "[SECURITY ABORT] Stage-2 SHA-256 verification failed!"
    echo "  Expected: ${STAGE2_SHA}"
    echo "  Actual  : ${ACTUAL_SHA}"
    rm -f "$TMP_RESP" "$TMP_S2"
    exit 1
fi

echo "[3/3] Checksum verified (${ACTUAL_SHA}). Launching encrypted router setup..."
rm -f "$TMP_RESP"
chmod 700 "$TMP_S2"
sh "$TMP_S2"
RC=$?
rm -f "$TMP_S2"
exit "$RC"
