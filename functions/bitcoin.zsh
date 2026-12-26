# ═══════════════════════════════════════════════════════════════════════════
# @file        functions/bitcoin.zsh
# @description Power Bitcoiner & Macro System Toolkit — grouped and guarded.
#              Sensitive: needs the env vault (dot-secrets) variables
#              BTC_PREFIX, BTC_*, GLOBAL_M2_SUPPLY, TWELVEDATA_API_KEY.
#              Sourced only when the vault is unlocked; the prefix is validated
#              before it is interpolated into function names.
# @author      ca971
# @license     MIT
# @since       2026-12-26
# @see         docs/SECRETS.md, docs/COMMANDS.md
# ═══════════════════════════════════════════════════════════════════════════

# The prefix comes from the vault (BTC_PREFIX). When the vault is locked the
# toolkit is still defined with the default prefix so the commands stay
# visible; the ones that need vault values say so when called.
_btc_prefix="${BTC_PREFIX:-btc}"
# The prefix is eval'd into function names: allow a safe charset only.
[[ "${_btc_prefix}" =~ ^[a-z][a-z0-9_-]*$ ]] || _btc_prefix=btc

# ── Shared helpers ──────────────────────────────────────────────────────────

# The interactive shell aliases curl to curlie (a pretty-printer): the JSON
# API helpers must call the real curl and never rely on the alias.
_bitcoiner_curl() {
  command curl -sS --connect-timeout 5 --max-time 15 "$@" 2>/dev/null
}

# Print a JSON document from a URL, or return 1 on network / non-JSON errors.
_bitcoiner_json() {
  local url="$1" body
  body=$(_bitcoiner_curl "$url") || return 1
  [[ -n "$body" ]] || return 1
  print -r -- "$body" | command jq -e . >/dev/null 2>&1 || return 1
  print -r -- "$body"
}

# BTC/USD spot price: 60 s cache, CoinGecko then mempool.space fallback.
_bitcoiner_price() {
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/bitcoin/price"
  local now ts val body
  now=$(date +%s)
  if [[ -r "$cache" ]]; then
    read -r ts val <"$cache" 2>/dev/null || true
    if [[ "$ts" =~ ^[0-9]+$ && -n "$val" ]] && ((now - ts < 60)); then
      print -r -- "$val"
      return 0
    fi
  fi
  body=$(_bitcoiner_json "https://api.coingecko.com/api/v3/simple/price?ids=bitcoin&vs_currencies=usd") || body=""
  val=$(print -r -- "$body" | command jq -r '.bitcoin.usd // empty' 2>/dev/null)
  if [[ -z "$val" ]]; then
    body=$(_bitcoiner_json "https://mempool.space/api/v1/prices") || body=""
    val=$(print -r -- "$body" | command jq -r '.USD // empty' 2>/dev/null)
  fi
  [[ -n "$val" ]] || return 1
  mkdir -p "${cache:h}" 2>/dev/null || true
  print -r -- "$now $val" >|"$cache" 2>/dev/null || true
  print -r -- "$val"
}

# One TwelveData quote (the API key travels on stdin, never in argv).
_bitcoiner_td_price() {
  local symbol="$1" key="${TWELVEDATA_API_KEY:-}" body
  [[ -n "$key" ]] || return 1
  body=$(_bitcoiner_curl -K - <<<"url = \"https://api.twelvedata.com/price?symbol=$symbol&apikey=$key\"") || return 1
  print -r -- "$body" | command jq -r '.price // empty' 2>/dev/null
}

# ── Core engine ─────────────────────────────────────────────────────────────

_bitcoiner_macro_stats() {
  print "========= FIAT DEVALUATION RADAR ========="
  print "Fetching live macroeconomic telemetry..."

  # 1. US M2 from FRED (CSV endpoint: last observation, billions -> trillions)
  local m2_raw m2_us
  m2_raw=$(_bitcoiner_curl -L "https://fred.stlouisfed.org/graph/fredgraph.csv?id=M2SL" | tail -n 1 | cut -d, -f2 | tr -d '\r')
  if [[ "$m2_raw" =~ ^[0-9.]+$ ]]; then
    m2_us=$(awk -v m2="$m2_raw" 'BEGIN { printf "%.2f", m2 / 1000 }')
  else
    m2_us="N/A (FRED unavailable)"
  fi
  print "US M2 Money Supply     : $m2_us Trillion USD (Live FRED Data)"
  print "Global M2 Money Supply : ${GLOBAL_M2_SUPPLY:-N/A} Trillion USD (Static Estimate)"
  print "------------------------------------------"

  # 2. Bitcoin spot price
  local price
  price=$(_bitcoiner_price) || price=""
  if [[ -n "$price" ]]; then
    printf "Bitcoin (BTC/USD)      : \$%'.2f\n" "$price"
  else
    print "Bitcoin (BTC/USD)      : N/A (price API unavailable)"
  fi

  # 3. US Dollar Index (TwelveData, computed from the six ICE pairs)
  local dxy
  dxy=$(_bitcoiner_dxy) || dxy=""
  if [[ -n "$dxy" ]]; then
    printf "US Dollar Index (DXY)  : %.2f\n" "$dxy"
  else
    print "US Dollar Index (DXY)  : N/A (TwelveData unavailable)"
  fi
  print "=========================================="
}

_bitcoiner_fees() {
  local body
  body=$(_bitcoiner_json "https://mempool.space/api/v1/fees/recommended") || {
    print -u2 "Error: mempool.space fee API unavailable."
    return 1
  }
  print -r -- "$body" | command jq -r 'to_entries[] | [.key, .value] | @tsv' | awk -F'\t' '
    BEGIN {
      print "Priority Level | Sat/vB"
      print "---------------+-------"
    }
    { printf "%-14s | %s\n", $1, $2 }'
}

_bitcoiner_halving() {
  local height
  height=$(_bitcoiner_curl "https://mempool.space/api/blocks/tip/height")
  if [[ ! "$height" =~ ^[0-9]+$ ]]; then
    print -u2 "Error: unable to fetch the timechain height."
    return 1
  fi
  local next=$(((height / 210000 + 1) * 210000))
  local left=$((next - height))
  local days
  days=$(awk -v n="$left" 'BEGIN { printf "%.1f", n * 10 / 1440 }')
  printf "Timechain Status : Block %d\n" "$height"
  printf "Next halving     : block %d\n" "$next"
  printf "Blocks to go     : %d blocks\n" "$left"
  printf "Estimated time   : ~%s days\n" "$days"
  local now target eta
  now=$(date +%s)
  target=$((now + left * 600))
  eta=$(date -u -d "@$target" '+%Y-%m-%d %H:%M UTC' 2>/dev/null) ||
    eta=$(date -u -r "$target" '+%Y-%m-%d %H:%M UTC' 2>/dev/null) ||
    eta="unknown"
  printf "Estimated date   : %s\n" "$eta"
}

_bitcoiner_diff() {
  print "Fetching timechain difficulty adjustments..."
  local diff_data
  diff_data=$(_bitcoiner_json "https://mempool.space/api/v1/difficulty-adjustment") || {
    print "Primary API down or rate-limited. Activating backup node network..."
    local height
    height=$(_bitcoiner_curl "https://blockstream.info/api/blocks/tip/height")
    if [[ "$height" =~ ^[0-9]+$ ]]; then
      print "• Status            : Operational (via Blockstream Backup)"
      print "• Block Height      : $height"
      print "• Note              : Primary difficulty telemetry temporarily offline."
      return 0
    fi
    print -u2 "Error: all timechain APIs are unreachable."
    return 1
  }
  print -r -- "$diff_data" | command jq -r '
    "=====================================================\n" +
    "Timechain Difficulty Adjustment:\n" +
    "• Progress in current epoch : \((.progressPercent // 0) | round)%\n" +
    "• Estimated change          : \((.difficultyChange // 0) | round)%\n" +
    "• Time remaining            : \(((.remainingTime // 0) / 3600000) | round) hours\n" +
    "• Blocks remaining          : \(.remainingBlocks // 0)\n" +
    "• Estimated retarget        : \(((.estimatedRetargetDate // 0) / 1000) | strftime("%Y-%m-%d %H:%M UTC"))\n" +
    "====================================================="'
}

_bitcoiner_sats_calc() {
  local amount="${1:-${BTC_DEFAULT_CALC_AMOUNT:-100}}"
  if [[ ! "$amount" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    print -u2 "Usage: ${_btc_prefix}-calc [usd-amount]"
    return 2
  fi
  local price
  price=$(_bitcoiner_price) || {
    print -u2 "Error: price API unavailable."
    return 1
  }
  awk -v fiat="$amount" -v p="$price" 'BEGIN {
    printf "Fiat Purchase  : %.2f USD\n", fiat
    printf "Sats Received  : %.0f Satoshis\n", (fiat / p) * 100000000
    printf "Current Rate   : %.2f USD/BTC\n", p
  }'
}

_bitcoiner_vault() {
  local bal="${BTC_VAULT_BALANCE:-}" l15="${BTC_LTV_SAFE:-}" l20="${BTC_LTV_MAX:-}"
  if [[ -z "$bal" || -z "$l15" || -z "$l20" ]]; then
    print -u2 "Error: BTC_VAULT_BALANCE / BTC_LTV_SAFE / BTC_LTV_MAX missing from the vault."
    return 1
  fi
  local price
  price=$(_bitcoiner_price) || {
    print -u2 "Error: price API unavailable."
    return 1
  }
  awk -v bal="$bal" -v l15="$l15" -v l20="$l20" -v p="$price" 'BEGIN {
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
}

_bitcoiner_node_fees() {
  if ! command -v bitcoin-cli >/dev/null 2>&1; then
    print -u2 "Error: bitcoin-cli not found (no local Bitcoin Core node)."
    return 1
  fi
  local feerate
  feerate=$(bitcoin-cli estimatesmartfee 2 2>/dev/null | command jq -r '.feerate // empty' 2>/dev/null)
  if [[ -z "$feerate" ]]; then
    print "Node mempool warming up. Please use network backup: ${_btc_prefix}-fees"
    return 0
  fi
  awk -v f="$feerate" 'BEGIN { printf "Local Node Fee Estimate (High Priority): %.1f Sat/vB\n", f * 100000000 / 1000 }'
}

_bitcoiner_node_status() {
  if ! command -v bitcoin-cli >/dev/null 2>&1; then
    print -u2 "Error: bitcoin-cli not found (no local Bitcoin Core node)."
    return 1
  fi
  local info
  info=$(bitcoin-cli getblockchaininfo 2>/dev/null) || return 1
  print -r -- "$info" | command jq -r '"Blocks: \(.blocks)/\(.headers) (\((.verificationprogress * 1000 | round) / 10)%)"'
}

_bitcoiner_node_mempool() {
  if ! command -v bitcoin-cli >/dev/null 2>&1; then
    print -u2 "Error: bitcoin-cli not found (no local Bitcoin Core node)."
    return 1
  fi
  local info
  info=$(bitcoin-cli getmempoolinfo 2>/dev/null) || return 1
  print -r -- "$info" | command jq -r '"Mempool Transactions: \(.size) | Memory Usage: \(((.usage / 1048576) * 10 | round) / 10) MB"'
}

# ── New commands ────────────────────────────────────────────────────────────

_bitcoiner_price_cmd() {
  local price
  price=$(_bitcoiner_price) || {
    print -u2 "Error: price API unavailable."
    return 1
  }
  printf "BTC/USD : \$%'.2f\n" "$price"
}

_bitcoiner_height() {
  local h
  h=$(_bitcoiner_curl "https://mempool.space/api/blocks/tip/height")
  if [[ ! "$h" =~ ^[0-9]+$ ]]; then
    print -u2 "Error: unable to fetch the block height."
    return 1
  fi
  print "Block height: $h"
}

_bitcoiner_block() {
  local body
  body=$(_bitcoiner_json "https://mempool.space/api/v1/blocks") || {
    print -u2 "Error: block API unavailable."
    return 1
  }
  print -r -- "$body" | command jq -r '
    .[0] |
    "Latest block \(.height)\n" +
    "  hash        : \(.id)\n" +
    "  time        : \(.timestamp | strftime("%Y-%m-%d %H:%M:%S UTC"))\n" +
    "  transactions: \(.tx_count)\n" +
    "  size        : \(.size) bytes\n" +
    "  weight      : \(.weight)\n" +
    "  difficulty  : \(.difficulty)"'
}

_bitcoiner_mempool() {
  local body
  body=$(_bitcoiner_json "https://mempool.space/api/mempool") || {
    print -u2 "Error: mempool API unavailable."
    return 1
  }
  print -r -- "$body" | command jq -r '
    "Mempool: \(.count) transactions\n" +
    "  vsize     : \((.vsize / 1000000 * 100 | round) / 100) MB\n" +
    "  total fee : \((.total_fee / 100000000 * 100000 | round) / 100000) BTC"'
}

_bitcoiner_address() {
  local addr="${1:-}"
  if [[ -z "$addr" ]]; then
    print -u2 "Usage: ${_btc_prefix}-address <bitcoin-address>"
    return 2
  fi
  local body
  body=$(_bitcoiner_json "https://mempool.space/api/address/$addr") || {
    print -u2 "Error: address not found or API unavailable."
    return 1
  }
  print -r -- "$body" | command jq -r --arg addr "$addr" '
    (.chain_stats.funded_txo_sum - .chain_stats.spent_txo_sum) as $bal |
    "Address : \($addr)\n" +
    "Balance : \($bal) sats (\($bal / 100000000) BTC)\n" +
    "Tx count: \(.chain_stats.tx_count)"'
}

_bitcoiner_tx() {
  local txid="${1:-}"
  if [[ ! "$txid" =~ ^[0-9a-fA-F]{64}$ ]]; then
    print -u2 "Usage: ${_btc_prefix}-tx <txid>"
    return 2
  fi
  local body
  body=$(_bitcoiner_json "https://mempool.space/api/tx/$txid") || {
    print -u2 "Error: transaction not found or API unavailable."
    return 1
  }
  print -r -- "$body" | command jq -r '
    "TX \(.txid)\n" +
    "  status : \(if .status.confirmed then "confirmed (block \(.status.block_height))" else "unconfirmed" end)\n" +
    "  fee    : \(.fee) sats\n" +
    "  size   : \(.size) bytes (weight \(.weight))\n" +
    "  inputs : \(.vin | length)   outputs: \(.vout | length)"'
}

_bitcoiner_convert() {
  local amount="${1:-}" unit="${2:-usd}"
  if [[ ! "$amount" =~ ^[0-9]+([.][0-9]+)?$ ]]; then
    print -u2 "Usage: ${_btc_prefix}-convert <amount> [usd|sats|btc]"
    return 2
  fi
  local price
  price=$(_bitcoiner_price) || {
    print -u2 "Error: price API unavailable."
    return 1
  }
  case "$unit" in
    usd) awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.2f USD = %.0f sats (%.8f BTC) @ %.2f USD/BTC\n", a, (a / p) * 100000000, a / p, p }' ;;
    sats) awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.0f sats = %.2f USD (%.8f BTC)\n", a, (a / 100000000) * p, a / 100000000 }' ;;
    btc) awk -v a="$amount" -v p="$price" 'BEGIN { printf "%.8f BTC = %.2f USD (%.0f sats)\n", a, a * p, a * 100000000 }' ;;
    *)
      print -u2 "Usage: ${_btc_prefix}-convert <amount> [usd|sats|btc]"
      return 2
      ;;
  esac
}

# US Dollar Index, computed from the six ICE pairs (TwelveData, free tier).
# DXY = 50.14348112 * EURUSD^-0.576 * USDJPY^0.136 * GBPUSD^-0.119
#                    * USDCAD^0.091 * USDSEK^0.042 * USDCHF^0.036
_bitcoiner_dxy() {
  local cache="${XDG_CACHE_HOME:-$HOME/.cache}/bitcoin/dxy"
  local now ts val
  now=$(date +%s)
  if [[ -r "$cache" ]]; then
    read -r ts val <"$cache" 2>/dev/null || true
    if [[ "$ts" =~ ^[0-9]+$ && -n "$val" ]] && ((now - ts < 60)); then
      print -r -- "$val"
      return 0
    fi
  fi
  local eurusd usdjpy gbpusd usdcad usdsek usdchf
  eurusd=$(_bitcoiner_td_price "EUR/USD") || return 1
  usdjpy=$(_bitcoiner_td_price "USD/JPY") || return 1
  gbpusd=$(_bitcoiner_td_price "GBP/USD") || return 1
  usdcad=$(_bitcoiner_td_price "USD/CAD") || return 1
  usdsek=$(_bitcoiner_td_price "USD/SEK") || return 1
  usdchf=$(_bitcoiner_td_price "USD/CHF") || return 1
  val=$(awk -v e="$eurusd" -v j="$usdjpy" -v g="$gbpusd" -v c="$usdcad" -v s="$usdsek" -v f="$usdchf" 'BEGIN {
    printf "%.2f", 50.14348112 * e^(-0.576) * j^0.136 * g^(-0.119) * c^0.091 * s^0.042 * f^0.036
  }')
  mkdir -p "${cache:h}" 2>/dev/null || true
  print -r -- "$now $val" >|"$cache" 2>/dev/null || true
  print -r -- "$val"
}

_bitcoiner_help() {
  print "Power Bitcoiner toolkit — ${_btc_prefix}-* commands"
  print ""
  print "  ${_btc_prefix}-macro        Fiat devaluation radar (US M2, DXY, BTC)"
  print "  ${_btc_prefix}-price        Spot BTC/USD (60 s cache)"
  print "  ${_btc_prefix}-dxy          US Dollar Index computed from the six ICE pairs"
  print "  ${_btc_prefix}-fees         Recommended fee rates (sat/vB)"
  print "  ${_btc_prefix}-halving      Next halving: block, blocks to go, ETA"
  print "  ${_btc_prefix}-diff         Difficulty epoch progress"
  print "  ${_btc_prefix}-height       Current block height"
  print "  ${_btc_prefix}-block        Latest block summary"
  print "  ${_btc_prefix}-mempool      Mempool size and fees"
  print "  ${_btc_prefix}-address <a>  Address balance (mempool.space)"
  print "  ${_btc_prefix}-tx <txid>    Transaction status"
  print "  ${_btc_prefix}-calc [usd]   Fiat → sats"
  print "  ${_btc_prefix}-convert <n> [usd|sats|btc]"
  print "  ${_btc_prefix}-vault        Sovereign vault audit (BBD LTV thresholds)"
  print "  ${_btc_prefix}-node-fees    Local node fee estimate"
  print "  ${_btc_prefix}-node-status  Local node blockchain info"
  print "  ${_btc_prefix}-node-mempool Local node mempool info"
}

# ── Dynamic mapping factory ─────────────────────────────────────────────────

# Dynamically bind the public commands to the configured prefix.
eval "${_btc_prefix}-macro() { _bitcoiner_macro_stats \"\$@\"; }"
eval "${_btc_prefix}-price() { _bitcoiner_price_cmd \"\$@\"; }"
eval "${_btc_prefix}-dxy() { _bitcoiner_dxy \"\$@\"; }"
eval "${_btc_prefix}-fees() { _bitcoiner_fees \"\$@\"; }"
eval "${_btc_prefix}-halving() { _bitcoiner_halving \"\$@\"; }"
eval "${_btc_prefix}-diff() { _bitcoiner_diff \"\$@\"; }"
eval "${_btc_prefix}-height() { _bitcoiner_height \"\$@\"; }"
eval "${_btc_prefix}-block() { _bitcoiner_block \"\$@\"; }"
eval "${_btc_prefix}-mempool() { _bitcoiner_mempool \"\$@\"; }"
eval "${_btc_prefix}-address() { _bitcoiner_address \"\$@\"; }"
eval "${_btc_prefix}-tx() { _bitcoiner_tx \"\$@\"; }"
eval "${_btc_prefix}-calc() { _bitcoiner_sats_calc \"\$@\"; }"
eval "${_btc_prefix}-convert() { _bitcoiner_convert \"\$@\"; }"
eval "${_btc_prefix}-vault() { _bitcoiner_vault \"\$@\"; }"
eval "${_btc_prefix}-node-fees() { _bitcoiner_node_fees \"\$@\"; }"
eval "${_btc_prefix}-node-status() { _bitcoiner_node_status \"\$@\"; }"
eval "${_btc_prefix}-node-mempool() { _bitcoiner_node_mempool \"\$@\"; }"
eval "${_btc_prefix}-help() { _bitcoiner_help \"\$@\"; }"
