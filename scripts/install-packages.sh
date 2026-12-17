#!/usr/bin/env bash
# Install the workstation package manifests.

set -euo pipefail

repo_dir=$(CDPATH='' cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)

has_command() {
  command -v "$1" >/dev/null 2>&1
}

if [[ "$(uname -s)" == "Darwin" ]]; then
  if ! has_command brew; then
    printf '%s\n' 'install-packages: Homebrew is required on macOS (https://brew.sh).' >&2
    exit 1
  fi

  brew bundle --file "$repo_dir/manifests/Brewfile"

  if [[ -f "$repo_dir/manifests/Brewfile.mas" ]]; then
    if has_command mas && [[ -n "$(mas list 2>/dev/null)" ]]; then
      brew bundle --file "$repo_dir/manifests/Brewfile.mas"
    else
      printf '%s\n' 'install-packages: skipping Mac App Store apps (mas not signed in).' >&2
    fi
  fi

  if [[ -f "$repo_dir/manifests/Brewfile.vscode" ]]; then
    vscode_bin="/Applications/Visual Studio Code.app/Contents/Resources/app/bin/code"
    if has_command code; then
      brew bundle --file "$repo_dir/manifests/Brewfile.vscode"
    elif [[ -x "$vscode_bin" ]]; then
      PATH="$(dirname "$vscode_bin"):$PATH" brew bundle --file "$repo_dir/manifests/Brewfile.vscode"
    else
      printf '%s\n' 'install-packages: skipping VS Code extensions (code CLI not found).' >&2
    fi
  fi
fi

if [[ ! -f "$repo_dir/manifests/uv-tools.txt" ]]; then
  printf '%s\n' 'install-packages: uv manifest not found' >&2
  exit 1
fi
if ! has_command uv; then
  printf '%s\n' 'install-packages: uv is required; install the global mise configuration first.' >&2
  exit 1
fi

while IFS= read -r line || [[ -n "$line" ]]; do
  [[ -z "$line" || "$line" == \#* ]] && continue
  read -r -a args <<<"$line"
  uv tool install --force "${args[@]}"
done <"$repo_dir/manifests/uv-tools.txt"
