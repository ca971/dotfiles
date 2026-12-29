#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        themes/starship-render.sh
# @description Render the powerline Starship theme for one palette/separator
#              pair into the XDG state directory. Never writes into the repo.
# @author      ca971
# @license     MIT
# @since       2026-12-28
# @see         themes/starship-selector.sh, themes/starship-powerline.toml
# ═══════════════════════════════════════════════════════════════════════════

set -eu

_palette="catppuccin_mocha"
_separator="slant"
_output=""

_usage() {
  cat <<'EOF'
usage: starship-render.sh [--palette NAME] [--separator NAME] [--output FILE]

Render themes/starship-powerline.toml with another palette and/or separator
glyph set. Palettes: catppuccin_mocha (default), catppuccin_macchiato,
catppuccin_frappe, catppuccin_latte, tokyonight, gruvbox_material, nord,
rose_pine, kanagawa, everforest, solarized_osaka, nvim_statusline.
Separators: slant (default), powerline, round.

Without --output the variant is written to
  ${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/starship/powerline-<palette>-<separator>.toml
The path of the rendered file is printed on stdout.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --palette)
      [ "$#" -ge 2 ] || {
        _usage >&2; exit 2
      }
      _palette=$2
      shift 2
      ;;
    --palette=*)
      _palette=${1#*=}
      shift
      ;;
    --separator)
      [ "$#" -ge 2 ] || {
        _usage >&2; exit 2
      }
      _separator=$2
      shift 2
      ;;
    --separator=*)
      _separator=${1#*=}
      shift
      ;;
    --output)
      [ "$#" -ge 2 ] || {
        _usage >&2; exit 2
      }
      _output=$2
      shift 2
      ;;
    --output=*)
      _output=${1#*=}
      shift
      ;;
    -h | --help)
      _usage
      exit 0
      ;;
    *)
      printf 'starship-render: unknown argument: %s\n' "$1" >&2
      _usage >&2
      exit 2
      ;;
  esac
done

case "${_palette}" in
  catppuccin_mocha | catppuccin_macchiato | catppuccin_frappe | catppuccin_latte | tokyonight | gruvbox_material | nord | rose_pine | kanagawa | everforest | solarized_osaka | nvim_statusline) ;;
  *)
    printf 'starship-render: unknown palette: %s\n' "${_palette}" >&2
    exit 2
    ;;
esac

case "${_separator}" in
  slant)
    _cap_left=""
    _divider=""
    _cap_right=""
    ;;
  powerline)
    _cap_left=""
    _divider=""
    _cap_right=""
    ;;
  round)
    _cap_left=""
    _divider=""
    _cap_right=""
    ;;
  *)
    printf 'starship-render: unknown separator: %s\n' "${_separator}" >&2
    exit 2
    ;;
esac

if [ -z "${_output}" ]; then
  if [ -n "${XDG_STATE_HOME:-}" ]; then
    _state_home="${XDG_STATE_HOME}"
  elif [ -n "${HOME:-}" ]; then
    _state_home="${HOME}/.local/state"
  else
    printf 'starship-render: neither XDG_STATE_HOME nor HOME is set\n' >&2
    exit 1
  fi
  _output="${_state_home}/dotfiles/starship/powerline-${_palette}-${_separator}.toml"
fi

_script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
_source="${_script_dir}/starship-powerline.toml"

if [ ! -f "${_source}" ]; then
  printf 'starship-render: missing source theme: %s\n' "${_source}" >&2
  exit 1
fi
if ! grep -Fq "[palettes.${_palette}]" "${_source}"; then
  printf 'starship-render: palette %s is not defined in %s\n' \
    "${_palette}" "${_source}" >&2
  exit 1
fi

_output_dir=$(dirname -- "${_output}")
mkdir -p -- "${_output_dir}" || {
  printf 'starship-render: cannot create %s\n' "${_output_dir}" >&2
  exit 1
}

_tmp="${_output}.tmp.$$"
trap 'rm -f "${_tmp}"' 0
trap 'rm -f "${_tmp}"; exit 1' HUP INT TERM

umask 077
if ! awk -v palette="${_palette}" \
  -v cap_left="${_cap_left}" \
  -v divider="${_divider}" \
  -v cap_right="${_cap_right}" '
  BEGIN { replaced = 0 }
  /^palette = "/ && !replaced {
    print "palette = \"" palette "\""
    replaced = 1
    next
  }
  {
    gsub(//, cap_left)
    gsub(//, divider)
    gsub(//, cap_right)
    print
  }
  END { if (!replaced) exit 1 }
' "${_source}" >"${_tmp}"; then
  printf 'starship-render: no palette line found in %s\n' "${_source}" >&2
  exit 1
fi

mv -f -- "${_tmp}" "${_output}"
printf '%s\n' "${_output}"
