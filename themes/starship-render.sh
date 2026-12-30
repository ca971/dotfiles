#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        themes/starship-render.sh
# @description Render the powerline or nerd Starship theme for one
#              palette/separator pair (and optional WSL Windows logo) into
#              the XDG state directory. Never writes into the repo.
# @author      ca971
# @license     MIT
# @since       2026-12-28
# @see         themes/starship-selector.sh, themes/starship-powerline.toml,
#              themes/starship-nerd.toml
# ═══════════════════════════════════════════════════════════════════════════

set -eu

_theme="powerline"
_palette="catppuccin_mocha"
_separator="slant"
_wsl=0
_output=""

_usage() {
  cat <<'EOF'
usage: starship-render.sh [--theme powerline|nerd] [--palette NAME]
                          [--separator NAME] [--wsl] [--output FILE]

Render themes/starship-<theme>.toml with another palette and/or separator
glyph set. Palettes: catppuccin_mocha (default), catppuccin_macchiato,
catppuccin_frappe, catppuccin_latte, tokyonight, gruvbox_material, nord,
rose_pine, kanagawa, everforest, solarized_osaka, nvim_statusline.
Separators: slant (default), powerline, round.
--wsl disables the built-in os module and renders the Windows glyph through
the custom.os module (WSL shows the Windows logo instead of the distro one).

Without --output the variant is written to
  ${XDG_STATE_HOME:-$HOME/.local/state}/dotfiles/starship/<theme>-<palette>-<separator>[-wsl].toml
The path of the rendered file is printed on stdout.
EOF
}

while [ "$#" -gt 0 ]; do
  case "$1" in
    --theme)
      [ "$#" -ge 2 ] || {
        _usage >&2; exit 2
      }
      _theme=$2
      shift 2
      ;;
    --theme=*)
      _theme=${1#*=}
      shift
      ;;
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
    --wsl)
      _wsl=1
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

case "${_theme}" in
  powerline | nerd) ;;
  *)
    printf 'starship-render: unknown theme: %s\n' "${_theme}" >&2
    exit 2
    ;;
esac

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

_starship_wsl_suffix=""
if [ "${_wsl}" = "1" ]; then
  _starship_wsl_suffix="-wsl"
fi

if [ -z "${_output}" ]; then
  if [ -n "${XDG_STATE_HOME:-}" ]; then
    _state_home="${XDG_STATE_HOME}"
  elif [ -n "${HOME:-}" ]; then
    _state_home="${HOME}/.local/state"
  else
    printf 'starship-render: neither XDG_STATE_HOME nor HOME is set\n' >&2
    exit 1
  fi
  _output="${_state_home}/dotfiles/starship/${_theme}-${_palette}-${_separator}${_starship_wsl_suffix}.toml"
fi

_script_dir=$(CDPATH='' cd -- "$(dirname -- "$0")" && pwd)
_source="${_script_dir}/starship-${_theme}.toml"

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
  -v cap_right="${_cap_right}" \
  -v theme="${_theme}" \
  -v wsl="${_wsl}" '
  BEGIN { replaced = 0; section = ""; custom_os = 0 }
  /^\[\[?[A-Za-z0-9_.-]+\]?\]$/ {
    section = $0
    if (section == "[custom.os]") custom_os = 1
    print
    next
  }
  /^palette = "/ && !replaced {
    print "palette = \"" palette "\""
    replaced = 1
    next
  }
  wsl == 1 && section == "[os]" && /^disabled = / {
    print "disabled = true"
    next
  }
  wsl == 1 && index($0, "$os") > 0 {
    if (theme == "powerline") {
      sub(/\$custom\$docker_context/, "$docker_context")
      sub(/\$os/, "$custom")
    } else {
      sub(/\$os/, "")
    }
  }
  {
    gsub(//, cap_left)
    gsub(//, divider)
    gsub(//, cap_right)
    print
  }
  END {
    if (!replaced) exit 1
    if (wsl == 1 && !custom_os) {
      print ""
      print "[custom.os]"
      print "when = true"
      print "format = \"[ $symbol]($style)\""
      print "symbol = \" \""
      print "style = \"bg:blue fg:base bold\""
    }
  }
' "${_source}" >"${_tmp}"; then
  printf 'starship-render: no palette line found in %s\n' "${_source}" >&2
  exit 1
fi

mv -f -- "${_tmp}" "${_output}"
printf '%s\n' "${_output}"
