# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/bitcoin.zsh
# @description Power Bitcoiner & Macro System Toolkit — grouped and guarded.
#              Sensitive: needs the env vault (dot-secrets) variables
#              BTC_PREFIX, BTC_*, GLOBAL_M2_SUPPLY, TWELVEDATA_API_KEY.
#              Sourced only when the vault is unlocked; the prefix is validated
#              before it is interpolated into function/alias names.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/SECRETS.md, docs/CHEATSHEET.md
# ═══════════════════════════════════════════════════════════════════════════

# Guard: no vault (locked) -> no BTC functions at all.
[[ -n "${BTC_PREFIX:-}" ]] || return 0
# The prefix is eval'd into function and alias names: allow a safe charset only.
[[ "${BTC_PREFIX}" =~ ^[a-z][a-z0-9_-]*$ ]] || return 0

_bitcoiner_macro_stats() {
    echo "========= FIAT DEVALUATION RADAR ========="
    echo "Fetching live macroeconomic telemetry..."

    # 1. Dynamic extraction of US M2 (FRED - St. Louis Fed)
    local m2_raw m2_us
    m2_raw=$(curl -sL --connect-timeout 5 --max-time 10 "https://fred.stlouisfed.org/series/M2SL" | grep -o 'class="series-meta-observation-value">[^<]*' | head -n 1 | cut -d'>' -f2 | tr -d ',')

    if [[ "$m2_raw" =~ ^[0-9.]+$ ]]; then
        m2_us=$(awk -v m2="$m2_raw" 'BEGIN {printf "%.2f", m2 / 1000}')
    else
        m2_us="N/A (Scrape blocked or timeout)"
    fi

    echo "US M2 Money Supply     : $m2_us Trillion USD (Live FRED Data)"
    echo "Global M2 Money Supply : $GLOBAL_M2_SUPPLY Trillion USD (Static Estimate)"
    echo "------------------------------------------"

    # 2. Fetch asset prices (Bitcoin - CoinGecko)
    local data btc_price
    data=$(curl -s --connect-timeout 5 --max-time 10 "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
    if [ -n "$data" ]; then
        btc_price=$(echo "$data" | jq -r '.bitcoin.usd // 0')
    else
        btc_price="0 (API timeout)"
    fi

    # 3. Extract DXY (via TwelveData professional API)
    local dxy
    if [[ "$TWELVEDATA_API_KEY" == "ta_cle_api_ici" || -z "$TWELVEDATA_API_KEY" ]]; then
        dxy="N/A (Requiert une clé d'API. Voir instructions.)"
    else
        local dxy_raw
        # The API key travels on stdin (curl -K -), never in argv (visible via ps).
        dxy_raw=$(printf 'url = "https://api.twelvedata.com/price?symbol=DXY&apikey=%s"\n' \
            "$TWELVEDATA_API_KEY" | curl -s --connect-timeout 5 -K - 2>/dev/null)

        # Extract the price. If there is an API error (e.g. invalid key), jq will return null
        if echo "$dxy_raw" | jq -e '.price' >/dev/null 2>&1; then
            dxy=$(echo "$dxy_raw" | jq -r '.price')
            # Format with 2 decimals
            dxy=$(awk -v d="$dxy" 'BEGIN {printf "%.2f", d}')
        else
            dxy="N/A (Clé invalide ou API bloquée)"
        fi
    fi

    printf "US Dollar Index (DXY)  : %s\n" "$dxy"
    if [[ "$btc_price" != "0 (API timeout)" ]]; then
        printf "Bitcoin (BTC/USD)      : $%'.2f\n" "$btc_price"
    else
        printf "Bitcoin (BTC/USD)      : %s\n" "$btc_price"
    fi
    echo "=========================================="
}

_bitcoiner_fees() {
    curl -s https://mempool.space/api/v1/fees/recommended | jq -r 'to_entries[] | [.key, .value] | @tsv' | awk -F'\t' '
    BEGIN {
        print "Priority Level | Sat/vB"
        print "---------------+-------"
    }
    {
        printf "%-14s | %s\n", $1, $2
    }'
}

_bitcoiner_halving() {
    local current_block
    current_block=$(curl -s https://mempool.space/api/blocks/tip/height)
    if [[ -z "$current_block" || ! "$current_block" =~ ^[0-9]+$ ]]; then
        echo "Error: Unable to fetch timechain data."
        return 1
    fi

    awk -v current="$current_block" 'BEGIN {
        halving = 1050000;
        restant = halving - current;
        jours = (restant * 10) / 1440;
        printf "Timechain Status : Block %'\''d\n", current
        printf "Blocks to 2028   : %'\''d blocks\n", restant
        printf "Estimated Time   : ~%.1f days left before subsidy halving\n", jours
    }'
}

_bitcoiner_diff() {
    local diff_data
    echo "Fetching timechain difficulty adjustments..."

    # Tentative principale via Mempool.space
    diff_data=$(curl -s --connect-timeout 5 --max-time 10 https://mempool.space/api/v1/difficulty-adjustment)

    # Robustness check: verify the expected key is not "null" or empty
    if [ -z "$diff_data" ] || echo "$diff_data" | jq -e '.progressPercent == null' >/dev/null 2>&1; then
        echo "Primary API down or rate-limited. Activating backup node network..."

        # Fall back to the Blockstream API (returns the raw current difficulty estimate)
        local backup_diff
        backup_diff=$(curl -s --connect-timeout 5 --max-time 10 https://blockstream.info/api/blocks/tip/height | awk '{print "Block Height: " $1}')
        if [ -n "$backup_diff" ]; then
            echo "• Status            : Operational (via Blockstream Backup)"
            echo "• network_status    : System online"
            echo "• Tip Info          : $backup_diff"
            echo "• Note              : Primary difficulty telemetry temporarily offline."
            return 0
        else
            echo "Error: All sovereign timechain APIs are currently unreachable."
            return 1
        fi
    fi

    # If the data is valid, run the original jq parsing
    echo "$diff_data" | jq -r '
    "=====================================================\n" +
    "Timechain Difficulty Adjustment:\n" +
    "• Progress in current epoch : \((.progressPercent // 0) | round)%\n" +
    "• Estimated change          : \((.difficultyChangeProgressPercent // 0) | round)%\n" +
    "• Time remaining            : \(((.remainingTime // 0) / 3600) | round) hours\n" +
    "====================================================="'
}

_bitcoiner_sats_calc() {
    local amount=${1:-$BTC_DEFAULT_CALC_AMOUNT}
    local price_data
    price_data=$(curl -s --connect-timeout 5 --max-time 10 "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
    if [ -z "$price_data" ]; then
        echo "Error: Network timeout or API rate limited."
        return 1
    fi
    echo "$price_data" | jq -r '.bitcoin.usd' | awk -v fiat="$amount" '
    {
        sats = (fiat / $1) * 100000000;
        printf "Fiat Purchase  : %'\''d USD\n", fiat
        printf "Sats Received  : %'\''d Satoshis\n", sats
        printf "Current Rate   : %'\''d USD/BTC\n", $1
    }'
}

_bitcoiner_vault() {
    local price_data
    price_data=$(curl -s --connect-timeout 5 --max-time 10 "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd")
    if [ -z "$price_data" ]; then
        echo "Error: Network timeout or API rate limited."
        return 1
    fi
    echo "$price_data" | jq -r '.bitcoin.usd' | awk -v bal="$BTC_VAULT_BALANCE" -v l15="$BTC_LTV_SAFE" -v l20="$BTC_LTV_MAX" '
    {
        valeur = bal * $1;
        ltv_safe_amt = valeur * l15;
        ltv_max_amt = valeur * l20;
        printf "=== SOVEREIGN VAULT AUDIT ===\n"
        printf "Total Reserves : %s BTC\n", bal
        printf "Net Worth (USD): $%'\''.2f USD\n", valeur
        printf "-----------------------------\n"
        printf "BBD Strategy (Borrow Risk Thresholds):\n"
        printf "• Safe Borrow Limit  (%.0f%% LTV) : $%'\''.2f USD (Risk: Low)\n", l15*100, ltv_safe_amt
        printf "• Max Borrow Limit   (%.0f%% LTV) : $%'\''.2f USD (Risk: Normal)\n", l20*100, ltv_max_amt
        printf "=============================\n"
    }'
}

_bitcoiner_node_fees() {
    bitcoin-cli estimatesmartfee 2 | jq -r '.feerate' | awk '
    {
        sat_vbyte = ($1 * 100000000) / 1000;
        if (sat_vbyte < 0) {
            print "Node Mempool warming up. Please use network backup: '$BTC_PREFIX'-fees"
        } else {
            printf "Local Node Fee Estimate (High Priority): %.1f Sat/vB\n", sat_vbyte
        }
    }' 2>/dev/null || echo "Error: Local Bitcoin Core node not reachable via RPC."
}

# ── 3. Dynamic Mapping Factory (Power User Metaprogramming) ─────────────────────


# Dynamically bind functions to the chosen prefix
eval "${BTC_PREFIX}-macro() { _bitcoiner_macro_stats \"\$@\"; }"
eval "${BTC_PREFIX}-fees() { _bitcoiner_fees \"\$@\"; }"
eval "${BTC_PREFIX}-halving() { _bitcoiner_halving \"\$@\"; }"
eval "${BTC_PREFIX}-diff() { _bitcoiner_diff \"\$@\"; }"
eval "${BTC_PREFIX}-calc() { _bitcoiner_sats_calc \"\$@\"; }"
eval "${BTC_PREFIX}-vault() { _bitcoiner_vault \"\$@\"; }"
eval "${BTC_PREFIX}-node-fees() { _bitcoiner_node_fees \"\$@\"; }"

# Dynamically bind aliases for the local node (Bitcoin Core RPC)
eval "alias ${BTC_PREFIX}-node-status=\"bitcoin-cli getblockchaininfo | jq -r '[.blocks, .headers, .verificationprogress] | \\\"Blocks: \\(.0)/\\(.1) (\\(.2)*100)%)\\\"'\""
eval "alias ${BTC_PREFIX}-node-mempool=\"bitcoin-cli getmempoolinfo | jq -r '\\\"Mempool Transactions: \\(..txid // .size) | Memory Usage: \\((.usage / 1024 / 1024) | round) MB\\\"'\""
