# ═══════════════════════════════════════════════════════════════════════════
# @file        shells/fish/bitcoin.fish
# @description Power Bitcoiner & Macro System Toolkit — grouped and guarded.
#              Sensitive: needs the env vault (dot-secrets) variables
#              BTC_PREFIX, BTC_*, GLOBAL_M2_SUPPLY, TWELVEDATA_API_KEY.
#              The prefix is validated before it is interpolated into
#              function names.
# @author      ca971
# @license     MIT
# @since       2026-12-27
# @see         functions/bitcoin.zsh, docs/SECRETS.md, docs/COMMANDS.md
# ═══════════════════════════════════════════════════════════════════════════

# The prefix comes from the vault (BTC_PREFIX). When the vault is locked the
# toolkit is still defined with the default prefix so the commands stay
# visible; the ones that need vault values say so when called.
set -g _btc_prefix btc
if set -q BTC_PREFIX; and string match -qr '^[a-z][a-z0-9_-]*$' -- "$BTC_PREFIX"
    set -g _btc_prefix "$BTC_PREFIX"
end

# ── Shared helpers ──────────────────────────────────────────────────────────

# The interactive shell aliases curl to curlie (a pretty-printer): the JSON
# API helpers must call the real curl and never rely on the alias.
function _bitcoiner_curl
    command curl -sS --connect-timeout 5 --max-time 15 $argv 2>/dev/null
end

# Print a JSON document from a URL, or return 1 on network / non-JSON errors.
function _bitcoiner_json
    set -l url $argv[1]
    set -l body "$(_bitcoiner_curl "$url")"
    or return 1
    test -n "$body"; or return 1
    printf '%s\n' "$body" | command jq -e . >/dev/null 2>&1; or return 1
    printf '%s\n' "$body"
end

# BTC/USD spot price: 60 s cache, CoinGecko then mempool.space fallback.
function _bitcoiner_price
    set -l cache "$HOME/.cache/bitcoin/price"
    if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
        set cache "$XDG_CACHE_HOME/bitcoin/price"
    end
    set -l now (command date +%s)
    if test -r "$cache"
        read -l ts val <"$cache"
        if string match -qr '^[0-9]+$' -- "$ts"; and test -n "$val"; and test (math "$now - $ts") -lt 60
            printf '%s\n' "$val"
            return 0
        end
    end
    set -l body "$(_bitcoiner_json 'https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd')"
    set -l val (printf '%s\n' "$body" | command jq -r '.bitcoin.usd // empty' 2>/dev/null)
    if test -z "$val"
        set body "$(_bitcoiner_json 'https://mempool.space/api/v1/prices')"
        set val (printf '%s\n' "$body" | command jq -r '.USD // empty' 2>/dev/null)
    end
    test -n "$val"; or return 1
    command mkdir -p (path dirname "$cache") 2>/dev/null
    printf '%s %s\n' "$now" "$val" >"$cache" 2>/dev/null
    printf '%s\n' "$val"
end

# One TwelveData quote (the API key travels on stdin, never in argv).
function _bitcoiner_td_price
    set -l symbol $argv[1]
    set -l key "$TWELVEDATA_API_KEY"
    test -n "$key"; or return 1
    set -l body "$(printf 'url = "https://api.twelvedata.com/price?symbol=%s&apikey=%s"\n' "$symbol" "$key" | _bitcoiner_curl -K -)"
    or return 1
    printf '%s\n' "$body" | command jq -r '.price // empty' 2>/dev/null
end

# ── Core engine ─────────────────────────────────────────────────────────────

function _bitcoiner_macro_stats
    echo "========= FIAT DEVALUATION RADAR ========="
    echo "Fetching live macroeconomic telemetry..."

    # 1. US M2 from FRED (CSV endpoint: last observation, billions -> trillions)
    set -l m2_raw (_bitcoiner_curl -L 'https://fred.stlouisfed.org/graph/fredgraph.csv?id=M2SL' | command tail -n 1 | command cut -d, -f2 | command tr -d '\r')
    set -l m2_us "N/A (FRED unavailable)"
    if string match -qr '^[0-9.]+$' -- "$m2_raw"
        set m2_us (command awk -v m2="$m2_raw" 'BEGIN { printf "%.2f", m2 / 1000 }')
    end
    printf 'US M2 Money Supply     : %s Trillion USD (Live FRED Data)\n' "$m2_us"
    set -l global_m2 "$GLOBAL_M2_SUPPLY"
    test -n "$global_m2"; or set global_m2 N/A
    printf 'Global M2 Money Supply : %s Trillion USD (Static Estimate)\n' "$global_m2"
    echo ------------------------------------------

    # 2. Bitcoin spot price
    set -l price (_bitcoiner_price)
    if test -n "$price"
        printf "Bitcoin (BTC/USD)      : \$%'.2f\n" "$price"
    else
        echo "Bitcoin (BTC/USD)      : N/A (price API unavailable)"
    end

    # 3. US Dollar Index (TwelveData, computed from the six ICE pairs)
    set -l dxy (_bitcoiner_dxy)
    if test -n "$dxy"
        printf "US Dollar Index (DXY)  : %.2f\n" "$dxy"
    else
        echo "US Dollar Index (DXY)  : N/A (TwelveData unavailable)"
    end
    echo "=========================================="
end

function _bitcoiner_fees
    set -l body "$(_bitcoiner_json 'https://mempool.space/api/v1/fees/recommended')"
    if test $status -ne 0
        echo "Error: mempool.space fee API unavailable." >&2
        return 1
    end
    printf '%s\n' "$body" | command jq -r 'to_entries[] | [.key, .value] | @tsv' | command awk -F'\t' '
    BEGIN {
      print "Priority Level | Sat/vB"
      print "---------------+-------"
    }
    { printf "%-14s | %s\n", $1, $2 }'
end

function _bitcoiner_halving
    set -l height (_bitcoiner_curl 'https://mempool.space/api/blocks/tip/height')
    if not string match -qr '^[0-9]+$' -- "$height"
        echo "Error: unable to fetch the timechain height." >&2
        return 1
    end
    set -l next (math "(floor($height / 210000) + 1) * 210000")
    set -l left (math "$next - $height")
    set -l days (command awk -v n="$left" 'BEGIN { printf "%.1f", n * 10 / 1440 }')
    printf 'Timechain Status : Block %s\n' "$height"
    printf 'Next halving     : block %s\n' "$next"
    printf 'Blocks to go     : %s blocks\n' "$left"
    printf 'Estimated time   : ~%s days\n' "$days"
    set -l now (command date +%s)
    set -l target (math "$now + $left * 600")
    set -l eta (command date -u -d "@$target" '+%Y-%m-%d %H:%M UTC' 2>/dev/null)
    if test $status -ne 0
        set eta (command date -u -r "$target" '+%Y-%m-%d %H:%M UTC' 2>/dev/null)
    end
    test -n "$eta"; or set eta unknown
    printf 'Estimated date   : %s\n' "$eta"
end

function _bitcoiner_diff
    echo "Fetching timechain difficulty adjustments..."
    set -l diff_data "$(_bitcoiner_json 'https://mempool.space/api/v1/difficulty-adjustment')"
    if test $status -ne 0
        echo "Primary API down or rate-limited. Activating backup node network..."
        set -l height (_bitcoiner_curl 'https://blockstream.info/api/blocks/tip/height')
        if string match -qr '^[0-9]+$' -- "$height"
            echo "• Status            : Operational (via Blockstream Backup)"
            echo "• Block Height      : $height"
            echo "• Note              : Primary difficulty telemetry temporarily offline."
            return 0
        end
        echo "Error: all timechain APIs are unreachable." >&2
        return 1
    end
    printf '%s\n' "$diff_data" | command jq -r '
    "=====================================================\n" +
    "Timechain Difficulty Adjustment:\n" +
    "• Progress in current epoch : \((.progressPercent // 0) | round)%\n" +
    "• Estimated change          : \((.difficultyChange // 0) | round)%\n" +
    "• Time remaining            : \(((.remainingTime // 0) / 3600000) | round) hours\n" +
    "• Blocks remaining          : \(.remainingBlocks // 0)\n" +
    "• Estimated retarget        : \(((.estimatedRetargetDate // 0) / 1000) | strftime("%Y-%m-%d %H:%M UTC"))\n" +
    "====================================================="'
end

function _bitcoiner_sats_calc
    set -l amount $argv[1]
    if test -z "$amount"
        set amount "$BTC_DEFAULT_CALC_AMOUNT"
    end
    if test -z "$amount"
        set amount 100
    end
    if not string match -qr '^[0-9]+([.][0-9]+)?$' -- "$amount"
        echo "Usage: $_btc_prefix-calc [usd-amount]" >&2
        return 2
    end
    set -l price (_bitcoiner_price)
    if test $status -ne 0
        echo "Error: price API unavailable." >&2
        return 1
    end
    command awk -v fiat="$amount" -v p="$price" 'BEGIN {
    printf "Fiat Purchase  : %.2f USD\n", fiat
    printf "Sats Received  : %.0f Satoshis\n", (fiat / p) * 100000000
    printf "Current Rate   : %.2f USD/BTC\n", p
  }'
end

function _bitcoiner_vault
    set -l bal "$BTC_VAULT_BALANCE"
    set -l l15 "$BTC_LTV_SAFE"
    set -l l20 "$BTC_LTV_MAX"
    if test -z "$bal"; or test -z "$l15"; or test -z "$l20"
        echo "Error: BTC_VAULT_BALANCE / BTC_LTV_SAFE / BTC_LTV_MAX missing from the vault." >&2
        return 1
    end
    set -l price (_bitcoiner_price)
    if test $status -ne 0
        echo "Error: price API unavailable." >&2
        return 1
    end
    command awk -v bal="$bal" -v l15="$l15" -v l20="$l20" -v p="$price" 'BEGIN {
    valeur = bal * p;
    printf "=== SOVEREIGN VAULT AUDIT ===\n"
    printf "Total Reserves : %s BTC\n", bal
    printf "Net Worth (USD): $%.2f USD\n", valeur
    printf "-----------------------------\n"
    printf "BBD Strategy (Borrow Risk Thresholds):\n"
    printf "• Safe Borrow Limit  (%.0f%% LTV) : $%.2f USD (Risk: Low)\n", l15 * 100, valeur * l15
    printf "• Max Borrow Limit   (%.0f%% LTV) : $%.2f USD (Risk: Normal)\n", l20 * 100, valeur * l20
    printf "=============================\n"
  }'
end

function _bitcoiner_node_fees
    if not type -q bitcoin-cli
        echo "Error: bitcoin-cli not found (no local Bitcoin Core node)." >&2
        return 1
    end
    set -l feerate (command bitcoin-cli estimatesmartfee 2 2>/dev/null | command jq -r '.feerate // empty' 2>/dev/null)
    if test -z "$feerate"
        echo "Node mempool warming up. Please use network backup: $_btc_prefix-fees"
        return 0
    end
    command awk -v f="$feerate" 'BEGIN { printf "Local Node Fee Estimate (High Priority): %.1f Sat/vB\n", f * 100000000 / 1000 }'
end

function _bitcoiner_node_status
    if not type -q bitcoin-cli
        echo "Error: bitcoin-cli not found (no local Bitcoin Core node)." >&2
        return 1
    end
    set -l info (command bitcoin-cli getblockchaininfo 2>/dev/null); or return 1
    printf '%s\n' "$info" | command jq -r '"Blocks: \(.blocks)/\(.headers) (\((.verificationprogress * 1000 | round) / 10)%)"'
end

function _bitcoiner_node_mempool
    if not type -q bitcoin-cli
        echo "Error: bitcoin-cli not found (no local Bitcoin Core node)." >&2
        return 1
    end
    set -l info (command bitcoin-cli getmempoolinfo 2>/dev/null); or return 1
    printf '%s\n' "$info" | command jq -r '"Mempool Transactions: \(.size) | Memory Usage: \(((.usage / 1048576) * 10 | round) / 10) MB"'
end

# ── New commands ────────────────────────────────────────────────────────────

function _bitcoiner_price_cmd
    set -l price (_bitcoiner_price)
    if test $status -ne 0
        echo "Error: price API unavailable." >&2
        return 1
    end
    printf "BTC/USD : \$%'.2f\n" "$price"
end

function _bitcoiner_height
    set -l h (_bitcoiner_curl 'https://mempool.space/api/blocks/tip/height')
    if not string match -qr '^[0-9]+$' -- "$h"
        echo "Error: unable to fetch the block height." >&2
        return 1
    end
    echo "Block height: $h"
end

function _bitcoiner_block
    set -l body "$(_bitcoiner_json 'https://mempool.space/api/v1/blocks')"
    if test $status -ne 0
        echo "Error: block API unavailable." >&2
        return 1
    end
    printf '%s\n' "$body" | command jq -r '
    .[0] |
    "Latest block \(.height)\n" +
    "  hash        : \(.id)\n" +
    "  time        : \(.timestamp | strftime("%Y-%m-%d %H:%M:%S UTC"))\n" +
    "  transactions: \(.tx_count)\n" +
    "  size        : \(.size) bytes\n" +
    "  weight      : \(.weight)\n" +
    "  difficulty  : \(.difficulty)"'
end

function _bitcoiner_mempool
    set -l body "$(_bitcoiner_json 'https://mempool.space/api/mempool')"
    if test $status -ne 0
        echo "Error: mempool API unavailable." >&2
        return 1
    end
    printf '%s\n' "$body" | command jq -r '
    "Mempool: \(.count) transactions\n" +
    "  vsize     : \((.vsize / 1000000 * 100 | round) / 100) MB\n" +
    "  total fee : \((.total_fee / 100000000 * 100000 | round) / 100000) BTC"'
end

function _bitcoiner_address
    set -l addr $argv[1]
    if test -z "$addr"
        echo "Usage: $_btc_prefix-address <bitcoin-address>" >&2
        return 2
    end
    set -l body "$(_bitcoiner_json "https://mempool.space/api/address/$addr")"
    if test $status -ne 0
        echo "Error: address not found or API unavailable." >&2
        return 1
    end
    printf '%s\n' "$body" | command jq -r --arg addr "$addr" '
    (.chain_stats.funded_txo_sum - .chain_stats.spent_txo_sum) as $bal |
    "Address : \($addr)\n" +
    "Balance : \($bal) sats (\($bal / 100000000) BTC)\n" +
    "Tx count: \(.chain_stats.tx_count)"'
end

function _bitcoiner_tx
    set -l txid $argv[1]
    if not string match -qr '^[0-9a-fA-F]{64}$' -- "$txid"
        echo "Usage: $_btc_prefix-tx <txid>" >&2
        return 2
    end
    set -l body "$(_bitcoiner_json "https://mempool.space/api/tx/$txid")"
    if test $status -ne 0
        echo "Error: transaction not found or API unavailable." >&2
        return 1
    end
    printf '%s\n' "$body" | command jq -r '
    "TX \(.txid)\n" +
    "  status : \(if .status.confirmed then "confirmed (block \(.status.block_height))" else "unconfirmed" end)\n" +
    "  fee    : \(.fee) sats\n" +
    "  size   : \(.size) bytes (weight \(.weight))\n" +
    "  inputs : \(.vin | length)   outputs: \(.vout | length)"'
end

function _bitcoiner_convert
    set -l amount $argv[1]
    set -l unit $argv[2]
    if test -z "$unit"
        set unit usd
    end
    if not string match -qr '^[0-9]+([.][0-9]+)?$' -- "$amount"
        echo "Usage: $_btc_prefix-convert <amount> [usd|sats|btc]" >&2
        return 2
    end
    set -l price (_bitcoiner_price)
    if test $status -ne 0
        echo "Error: price API unavailable." >&2
        return 1
    end
    switch "$unit"
        case usd
            command awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.2f USD = %.0f sats (%.8f BTC) @ %.2f USD/BTC\n", a, (a / p) * 100000000, a / p, p }'
        case sats
            command awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.0f sats = %.2f USD (%.8f BTC)\n", a, (a / 100000000) * p, a / 100000000 }'
        case btc
            command awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.8f BTC = %.2f USD (%.0f sats)\n", a, a * p, a * 100000000 }'
        case '*'
            echo "Usage: $_btc_prefix-convert <amount> [usd|sats|btc]" >&2
            return 2
    end
end

# US Dollar Index, computed from the six ICE pairs (TwelveData, free tier).
# DXY = 50.14348112 * EURUSD^-0.576 * USDJPY^0.136 * GBPUSD^-0.119
#                    * USDCAD^0.091 * USDSEK^0.042 * USDCHF^0.036
function _bitcoiner_dxy
    set -l cache "$HOME/.cache/bitcoin/dxy"
    if set -q XDG_CACHE_HOME; and test -n "$XDG_CACHE_HOME"
        set cache "$XDG_CACHE_HOME/bitcoin/dxy"
    end
    set -l now (command date +%s)
    if test -r "$cache"
        read -l ts val <"$cache"
        if string match -qr '^[0-9]+$' -- "$ts"; and test -n "$val"; and test (math "$now - $ts") -lt 60
            printf '%s\n' "$val"
            return 0
        end
    end
    set -l eurusd (_bitcoiner_td_price "EUR/USD"); or return 1
    set -l usdjpy (_bitcoiner_td_price "USD/JPY"); or return 1
    set -l gbpusd (_bitcoiner_td_price "GBP/USD"); or return 1
    set -l usdcad (_bitcoiner_td_price "USD/CAD"); or return 1
    set -l usdsek (_bitcoiner_td_price "USD/SEK"); or return 1
    set -l usdchf (_bitcoiner_td_price "USD/CHF"); or return 1
    set -l val (command awk -v e="$eurusd" -v j="$usdjpy" -v g="$gbpusd" -v c="$usdcad" -v s="$usdsek" -v f="$usdchf" 'BEGIN {
    printf "%.2f", 50.14348112 * e^(-0.576) * j^0.136 * g^(-0.119) * c^0.091 * s^0.042 * f^0.036
  }')
    command mkdir -p (path dirname "$cache") 2>/dev/null
    printf '%s %s\n' "$now" "$val" >"$cache" 2>/dev/null
    printf '%s\n' "$val"
end

function _bitcoiner_help
    printf 'Power Bitcoiner toolkit — %s-* commands\n' "$_btc_prefix"
    echo ""
    printf '  %s-macro        Fiat devaluation radar (US M2, DXY, BTC)\n' "$_btc_prefix"
    printf '  %s-price        Spot BTC/USD (60 s cache)\n' "$_btc_prefix"
    printf '  %s-dxy          US Dollar Index computed from the six ICE pairs\n' "$_btc_prefix"
    printf '  %s-fees         Recommended fee rates (sat/vB)\n' "$_btc_prefix"
    printf '  %s-halving      Next halving: block, blocks to go, ETA\n' "$_btc_prefix"
    printf '  %s-diff         Difficulty epoch progress\n' "$_btc_prefix"
    printf '  %s-height       Current block height\n' "$_btc_prefix"
    printf '  %s-block        Latest block summary\n' "$_btc_prefix"
    printf '  %s-mempool      Mempool size and fees\n' "$_btc_prefix"
    printf '  %s-address <a>  Address balance (mempool.space)\n' "$_btc_prefix"
    printf '  %s-tx <txid>    Transaction status\n' "$_btc_prefix"
    printf '  %s-calc [usd]   Fiat → sats\n' "$_btc_prefix"
    printf '  %s-convert <n> [usd|sats|btc]\n' "$_btc_prefix"
    printf '  %s-vault        Sovereign vault audit (BBD LTV thresholds)\n' "$_btc_prefix"
    printf '  %s-node-fees    Local node fee estimate\n' "$_btc_prefix"
    printf '  %s-node-status  Local node blockchain info\n' "$_btc_prefix"
    printf '  %s-node-mempool Local node mempool info\n' "$_btc_prefix"
end

# ── Dynamic mapping factory ─────────────────────────────────────────────────

# Dynamically bind the public commands to the configured prefix.
set -l _btc_public macro price dxy fees halving diff height block mempool address tx calc convert vault node-fees node-status node-mempool help
set -l _btc_impl _bitcoiner_macro_stats _bitcoiner_price_cmd _bitcoiner_dxy _bitcoiner_fees _bitcoiner_halving _bitcoiner_diff _bitcoiner_height _bitcoiner_block _bitcoiner_mempool _bitcoiner_address _bitcoiner_tx _bitcoiner_sats_calc _bitcoiner_convert _bitcoiner_vault _bitcoiner_node_fees _bitcoiner_node_status _bitcoiner_node_mempool _bitcoiner_help
set -l _btc_i 1
while test $_btc_i -le (count $_btc_public)
    eval "function $_btc_prefix-$_btc_public[$_btc_i]; $_btc_impl[$_btc_i] \$argv; end"
    set _btc_i (math "$_btc_i + 1")
end
