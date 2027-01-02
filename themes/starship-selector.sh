#!/bin/sh
# ═══════════════════════════════════════════════════════════════════════════
# @file        themes/starship-selector.sh
# @description Single Starship theme resolver for every shell. Sourced by Bash
#              and zsh; Fish, Nushell and PowerShell call --print-theme.
# @author      ca971
# @license     MIT
# @since       2025-07-15
# @see         README.md, docs/SHELLS.md
# ═══════════════════════════════════════════════════════════════════════════

# Canonical manual override (safe allowlist only).
if [ -n "${DOTFILES_STARSHIP_THEME:-}" ]; then
  case "${DOTFILES_STARSHIP_THEME}" in
    powerline | minimal | nerd)
      _starship_theme="${DOTFILES_STARSHIP_THEME}"
      ;;
    *)
      printf 'starship-selector: ignoring invalid DOTFILES_STARSHIP_THEME=%s\n' \
        "${DOTFILES_STARSHIP_THEME}" >&2
      _starship_theme=""
      ;;
  esac
else
  _starship_theme=""
fi

# Persisted selection written by `dot theme ...` (read by every shell at
# startup, so a theme/palette/separator chosen in one terminal survives a
# restart). Environment variables still take precedence.
_starship_conf_dir="${XDG_CONFIG_HOME:-${HOME:-}/.config}/dotfiles"
_starship_conf="${_starship_conf_dir}/starship-theme.conf"
_starship_saved_theme=""
_starship_saved_palette=""
_starship_saved_separator=""
if [ -r "${_starship_conf}" ]; then
  while IFS='=' read -r _key _value; do
    case "${_key}" in
      theme) _starship_saved_theme="${_value}" ;;
      palette) _starship_saved_palette="${_value}" ;;
      separator) _starship_saved_separator="${_value}" ;;
    esac
  done <"${_starship_conf}"
fi
if [ -z "${_starship_theme}" ]; then
  case "${_starship_saved_theme}" in
    powerline | minimal | nerd) _starship_theme="${_starship_saved_theme}" ;;
  esac
fi

_starship_save_option() {
  mkdir -p "${_starship_conf_dir}" 2>/dev/null || return 1
  _tmp="${_starship_conf}.tmp.$$"
  if [ -f "${_starship_conf}" ]; then
    grep -v "^${1}=" "${_starship_conf}" >"${_tmp}" 2>/dev/null || :
  else
    : >"${_tmp}"
  fi
  printf '%s=%s\n' "$1" "$2" >>"${_tmp}"
  mv -f "${_tmp}" "${_starship_conf}" || return 1
  chmod 600 "${_starship_conf}" 2>/dev/null || true
}

if [ -z "${_starship_theme}" ]; then
  case "${DOTFILES_STARSHIP_CONTEXT:-}" in
    workstation)
      _starship_theme="powerline"
      ;;
    ssh | container | freebsd)
      _starship_theme="minimal"
      ;;
    k8s | vm | proxmox)
      _starship_theme="nerd"
      ;;
    "")
      ;;
    *)
      printf 'starship-selector: ignoring invalid DOTFILES_STARSHIP_CONTEXT=%s\n' \
        "${DOTFILES_STARSHIP_CONTEXT}" >&2
      ;;
  esac
fi

if [ -z "${_starship_theme}" ]; then
  if [ -f "/etc/pve/.version" ] || [ -d "/etc/pve" ]; then
    _starship_theme="nerd"
  elif [ -f "/var/run/secrets/kubernetes.io/serviceaccount/token" ]; then
    _starship_theme="nerd"
  elif [ -n "${PROXMOX_HOST:-}" ] || [ -n "${K8S_NODE:-}" ]; then
    _starship_theme="nerd"
  elif [ -r "/sys/class/dmi/id/product_name" ] &&
    grep -qiE 'virtual|vmware|kvm|xen|qemu|hyper-v|bochs' \
      "/sys/class/dmi/id/product_name" 2>/dev/null; then
    _starship_theme="nerd"
  elif command -v systemd-detect-virt >/dev/null 2>&1 &&
    _starship_virt="$(systemd-detect-virt 2>/dev/null)" &&
    [ -n "${_starship_virt}" ] && [ "${_starship_virt}" != "none" ]; then
    _starship_theme="nerd"
  elif [ -n "${SSH_CONNECTION:-}" ] || [ -n "${SSH_CLIENT:-}" ] || [ -n "${SSH_TTY:-}" ]; then
    _starship_theme="minimal"
  elif [ -f "/.dockerenv" ] || [ -f "/run/.containerenv" ]; then
    _starship_theme="minimal"
  elif [ -f "/proc/1/cgroup" ] &&
    grep -qE 'docker|lxc|containerd|podman' "/proc/1/cgroup" 2>/dev/null; then
    _starship_theme="minimal"
  elif [ -f "/conf/config.xml" ] && [ -d "/usr/local/etc/rc.d" ]; then
    _starship_theme="minimal"
  elif [ -n "${OSTYPE:-}" ] && [ "${OSTYPE#freebsd}" != "${OSTYPE}" ]; then
    _starship_theme="minimal"
  elif [ -z "${OSTYPE:-}" ] && [ "$(uname -s 2>/dev/null)" = "FreeBSD" ]; then
    _starship_theme="minimal"
  else
    _starship_theme="powerline"
  fi
fi

_starship_themes_dir="${DOTFILES_DIR:-${HOME}/dev/src/github.com/ca971/dotfiles}/themes"
_starship_theme_file="${_starship_themes_dir}/starship-${_starship_theme}.toml"

if [ ! -f "${_starship_theme_file}" ]; then
  _starship_theme="powerline"
  _starship_theme_file="${_starship_themes_dir}/starship-powerline.toml"
fi

# Powerline-only appearance options. Both are allowlisted; invalid values are
# ignored with a warning, like DOTFILES_STARSHIP_THEME. The defaults reproduce
# the checked-in theme exactly.
_starship_palette="catppuccin_mocha"
_starship_separator="slant"
case "${_starship_saved_palette}" in
  catppuccin_mocha | catppuccin_macchiato | catppuccin_frappe | catppuccin_latte | tokyonight | gruvbox_material | nord | rose_pine | kanagawa | everforest | solarized_osaka | nvim_statusline)
    _starship_palette="${_starship_saved_palette}"
    ;;
esac
case "${_starship_saved_separator}" in
  slant | powerline | round) _starship_separator="${_starship_saved_separator}" ;;
esac

if [ -n "${DOTFILES_STARSHIP_PALETTE:-}" ]; then
  case "${DOTFILES_STARSHIP_PALETTE}" in
    catppuccin_mocha | catppuccin_macchiato | catppuccin_frappe | catppuccin_latte | tokyonight | gruvbox_material | nord | rose_pine | kanagawa | everforest | solarized_osaka | nvim_statusline)
      _starship_palette="${DOTFILES_STARSHIP_PALETTE}"
      ;;
    *)
      printf 'starship-selector: ignoring invalid DOTFILES_STARSHIP_PALETTE=%s\n' \
        "${DOTFILES_STARSHIP_PALETTE}" >&2
      ;;
  esac
fi

if [ -n "${DOTFILES_STARSHIP_SEPARATOR:-}" ]; then
  case "${DOTFILES_STARSHIP_SEPARATOR}" in
    slant | powerline | round)
      _starship_separator="${DOTFILES_STARSHIP_SEPARATOR}"
      ;;
    *)
      printf 'starship-selector: ignoring invalid DOTFILES_STARSHIP_SEPARATOR=%s\n' \
        "${DOTFILES_STARSHIP_SEPARATOR}" >&2
      ;;
  esac
fi

# WSL runs the Linux binary but should show the Windows logo: the renderer
# swaps the built-in os module for the custom.os module in a WSL variant.
# DOTFILES_STARSHIP_WSL=1 forces it, =0 disables it (tests/CI), unset detects
# WSL from WSL_DISTRO_NAME or the kernel version string.
_starship_wsl=0
case "${DOTFILES_STARSHIP_WSL:-}" in
  1) _starship_wsl=1 ;;
  0) _starship_wsl=0 ;;
  *)
    if [ -n "${WSL_DISTRO_NAME:-}" ] ||
      { [ -r /proc/version ] && grep -qi microsoft /proc/version 2>/dev/null; }; then
      _starship_wsl=1
    fi
    ;;
esac

# Starship cannot pick a palette from the environment, so a non-default
# powerline or nerd variant is rendered into the XDG state directory and
# STARSHIP_CONFIG points at that copy. The default stays the checked-in file.
if { [ "${_starship_theme}" = "powerline" ] || [ "${_starship_theme}" = "nerd" ]; } &&
  { [ "${_starship_palette}" != "catppuccin_mocha" ] ||
    [ "${_starship_separator}" != "slant" ] || [ "${_starship_wsl}" = "1" ]; }; then
  _starship_state_home="${XDG_STATE_HOME:-}"
  if [ -z "${_starship_state_home}" ] && [ -n "${HOME:-}" ]; then
    _starship_state_home="${HOME}/.local/state"
  fi
  if [ -n "${_starship_state_home}" ]; then
    _starship_wsl_suffix=""
    if [ "${_starship_wsl}" = "1" ]; then
      _starship_wsl_suffix="-wsl"
    fi
    _starship_variant="${_starship_state_home}/dotfiles/starship/${_starship_theme}-${_starship_palette}-${_starship_separator}${_starship_wsl_suffix}.toml"
    _starship_renderer="${_starship_themes_dir}/starship-render.sh"
    if [ ! -f "${_starship_variant}" ] ||
      [ "${_starship_variant}" -ot "${_starship_theme_file}" ] ||
      [ "${_starship_variant}" -ot "${_starship_renderer}" ]; then
      _starship_render_ok=0
      if [ "${_starship_wsl}" = "1" ]; then
        if sh "${_starship_renderer}" --theme "${_starship_theme}" \
          --palette "${_starship_palette}" \
          --separator "${_starship_separator}" --wsl \
          --output "${_starship_variant}" >/dev/null; then
          _starship_render_ok=1
        fi
      elif sh "${_starship_renderer}" --theme "${_starship_theme}" \
        --palette "${_starship_palette}" \
        --separator "${_starship_separator}" \
        --output "${_starship_variant}" >/dev/null; then
        _starship_render_ok=1
      fi
      if [ "${_starship_render_ok}" = "1" ]; then
        :
      else
        printf 'starship-selector: cannot render the %s variant; using the default theme\n' \
          "${_starship_theme}" >&2
        _starship_variant=""
      fi
    fi
    if [ -n "${_starship_variant}" ] && [ -f "${_starship_variant}" ]; then
      _starship_theme_file="${_starship_variant}"
    fi
  else
    printf 'starship-selector: no XDG_STATE_HOME or HOME for the powerline variant; using the default theme\n' >&2
  fi
fi

_starship_selector_mode=""
case "${0##*/}" in
  starship-selector.sh)
    _starship_selector_mode="${1:-}"
    ;;
esac

case "${_starship_selector_mode}" in
  --print-theme)
    printf '%s\n' "${_starship_theme}"
    ;;
  --print-config)
    printf '%s\n' "${_starship_theme_file}"
    ;;
  --print-palette)
    printf '%s\n' "${_starship_palette}"
    ;;
  --print-separator)
    printf '%s\n' "${_starship_separator}"
    ;;
  --set-theme)
    case "${2:-}" in
      powerline | minimal | nerd) _starship_save_option theme "${2}" ;;
      *)
        printf 'starship-selector: invalid theme: %s\n' "${2:-}" >&2
        exit 2
        ;;
    esac
    ;;
  --set-palette)
    case "${2:-}" in
      catppuccin_mocha | catppuccin_macchiato | catppuccin_frappe | catppuccin_latte | tokyonight | gruvbox_material | nord | rose_pine | kanagawa | everforest | solarized_osaka | nvim_statusline)
        _starship_save_option palette "${2}"
        ;;
      *)
        printf 'starship-selector: invalid palette: %s\n' "${2:-}" >&2
        exit 2
        ;;
    esac
    ;;
  --set-separator)
    case "${2:-}" in
      slant | powerline | round) _starship_save_option separator "${2}" ;;
      *)
        printf 'starship-selector: invalid separator: %s\n' "${2:-}" >&2
        exit 2
        ;;
    esac
    ;;
  "")
    STARSHIP_THEME="${_starship_theme}"
    STARSHIP_CONFIG="${_starship_theme_file}"
    export STARSHIP_THEME STARSHIP_CONFIG
    ;;
  *)
    printf 'usage: %s [--print-theme|--print-config|--print-palette|--print-separator|--set-theme NAME|--set-palette NAME|--set-separator NAME]\n' "$0" >&2
    exit 2
    ;;
esac

unset _starship_theme _starship_themes_dir _starship_theme_file _starship_virt \
  _starship_selector_mode _starship_palette _starship_separator \
  _starship_state_home _starship_variant _starship_renderer _starship_wsl \
  _starship_wsl_suffix _starship_render_ok \
  _starship_conf_dir _starship_conf _starship_saved_theme _starship_saved_palette \
  _starship_saved_separator _key _value _tmp
