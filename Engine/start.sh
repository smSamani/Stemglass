#!/bin/bash
# A clean Mac only needs the system shell, curl and tar to bootstrap CPython.
set -euo pipefail
export PATH=/usr/bin:/bin
here="$(cd "$(dirname "$0")" && pwd)"
cache=$4
job=$2
mkdir -p "$cache"
if [[ ! -x "$cache/python/bin/python3.11" ]]; then
    printf python > "$job/error"
    printf "Installing Python" > "$job/setup"
    temp=$(mktemp -d "$cache/.python.XXXXXXXX")
    trap 'rm -r "$temp"' EXIT
    curl -q -fsSL --proto '=https' --proto-redir '=https' --retry 3 --connect-timeout 20 --max-time 300 \
      'https://github.com/astral-sh/python-build-standalone/releases/download/20261215/cpython-3.11.18%2B20261215-aarch64-apple-darwin-install_only_stripped.tar.gz' -o "$temp/python.tar.gz"
    (cd "$temp"; echo '4532afc17efb9c01267f8ff8e691b5cbd7479e5dfa77c8987043c8d6124af2c8  python.tar.gz' | shasum -a 256 -c -)
    tar -xzf "$temp/python.tar.gz" -C "$temp"
    mv "$temp/python" "$cache/python"
    rm -r "$temp"
    trap - EXIT
fi
exec "$cache/python/bin/python3.11" -IB "$here/setup.py" "$@"
