#!/bin/sh
# @file        scripts/run-python.sh
# @description Run Python with a >=3.11 interpreter (tomllib): prefer a native
#              interpreter (not a mise shim), otherwise the mise toolchain.
set -eu
for candidate in /opt/homebrew/bin/python3 /usr/local/bin/python3 /usr/bin/python3 \
  /usr/local/bin/python3.13 /usr/local/bin/python3.12 /usr/pkg/bin/python3.12 \
  python3 python3.13 python3.12; do
  if ! command -v "$candidate" >/dev/null 2>&1; then
    continue
  fi
  case "$(command -v "$candidate")" in
    */mise/shims/*) continue ;;
  esac
  if "$candidate" -c 'import tomllib' >/dev/null 2>&1; then
    exec "$candidate" "$@"
  fi
done
if command -v mise >/dev/null 2>&1; then
  exec mise exec -- python "$@"
fi
printf '%s\n' 'run-python: no Python >= 3.11 interpreter found' >&2
exit 127
