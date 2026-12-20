#!/bin/bash
# 1p installer - ProjectDiscovery tools + 1p wrapper
# usage: ./install.sh [--dir /custom/install/path]
set -euo pipefail

DIR="${HOME}/.local/bin"
[ "${1:-}" = "--dir" ] && [ -n "${2:-}" ] && DIR="$2"
mkdir -p "$DIR"

TOOLS="httpx katana nuclei naabu dnsx"
OS=$(uname -s)
case "$OS" in
  Linux)  GOOS=linux ;;
  Darwin) GOOS=macOS ;;
  *) echo "[!] unsupported os: $OS"; exit 1 ;;
esac
ARCH=$(uname -m)
case "$ARCH" in
  x86_64)  GOARCH=amd64 ;;
  aarch64|arm64) GOARCH=arm64 ;;
  *) echo "[!] unsupported arch: $ARCH"; exit 1 ;;
esac

for dep in curl unzip; do
  command -v "$dep" >/dev/null || { echo "[!] missing dep: $dep"; exit 1; }
done

is_pd() { command -v "$1" >/dev/null 2>&1 && "$1" -version 2>/dev/null | grep -qi "current version"; }

fetch() {  # fetch <tool>
  local t="$1" name="$t"
  # httpx name conflict guard: never clobber an existing non-PD httpx
  if [ "$t" = "httpx" ] && command -v httpx >/dev/null 2>&1 && ! is_pd httpx; then
    name="httpx-pd"
  fi
  if is_pd "$name"; then
    echo "[=] $name already installed"; return 0
  fi
  local ver
  ver=$(curl -sSfL "https://api.github.com/repos/projectdiscovery/$t/releases/latest" \
        | grep -o '"tag_name": *"[^"]*"' | head -1 | grep -o '[0-9.]*')
  [ -n "$ver" ] || { echo "[!] cannot resolve latest version of $t"; exit 1; }
  local url="https://github.com/projectdiscovery/$t/releases/download/v${ver}/${t}_${ver}_${GOOS}_${GOARCH}.zip"
  echo "[+] $t v$ver -> $DIR/$name"
  local tmp; tmp=$(mktemp -d)
  curl -sSfL "$url" -o "$tmp/t.zip"
  unzip -o -j "$tmp/t.zip" -d "$tmp" >/dev/null
  chmod +x "$tmp/$t"
  mv "$tmp/$t" "$DIR/$name"
  rm -rf "$tmp"
}

for t in $TOOLS; do fetch "$t"; done

# install 1p + 1p-net
cp "$(dirname "$0")/1p" "$DIR/1p"
cp "$(dirname "$0")/1p-net" "$DIR/1p-net"
chmod +x "$DIR/1p" "$DIR/1p-net"
echo "[+] 1p and 1p-net installed"

# PATH check
case ":$PATH:" in
  *":$DIR:"*) ;;
  *) echo
     echo "[!] add to PATH:"
     echo "    echo 'export PATH=\"$DIR:\$PATH\"' >> ~/.bashrc && source ~/.bashrc" ;;
esac

echo
echo "[*] done. run: 1p targets.txt"
