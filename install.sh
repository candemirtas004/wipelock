#!/bin/sh
# wipelock installer — downloads the latest prebuilt binary from GitHub Releases.
#   curl -fsSL https://raw.githubusercontent.com/candemirtas004/wipelock/main/install.sh | sh
# Set WIPELOCK_INSTALL_DIR to install somewhere other than /usr/local/bin.
set -eu

REPO="candemirtas004/wipelock"
ASSET="wipelock-macos-universal.tar.gz"
BASE_URL="https://github.com/$REPO/releases/latest/download"
INSTALL_DIR="${WIPELOCK_INSTALL_DIR:-/usr/local/bin}"

say() { printf '%s\n' "$*"; }
die() { printf 'wipelock install: %s\n' "$*" >&2; exit 1; }

[ "$(uname -s)" = "Darwin" ] || die "wipelock only runs on macOS."

TMP="$(mktemp -d)"
trap 'rm -rf "$TMP"' EXIT

say "Downloading wipelock…"
curl -fsSL "$BASE_URL/$ASSET" -o "$TMP/$ASSET" || die "download failed."
curl -fsSL "$BASE_URL/$ASSET.sha256" -o "$TMP/$ASSET.sha256" || die "checksum download failed."
(cd "$TMP" && shasum -a 256 -c "$ASSET.sha256" >/dev/null) || die "checksum mismatch, aborting."

tar -xzf "$TMP/$ASSET" -C "$TMP"
xattr -d com.apple.quarantine "$TMP/wipelock" 2>/dev/null || true

SUDO=""
if [ ! -d "$INSTALL_DIR" ] && ! mkdir -p "$INSTALL_DIR" 2>/dev/null; then SUDO="sudo"; fi
if [ -z "$SUDO" ] && [ ! -w "$INSTALL_DIR" ]; then SUDO="sudo"; fi
if [ -n "$SUDO" ]; then
  say "Installing to $INSTALL_DIR (your password is needed)…"
  sudo mkdir -p "$INSTALL_DIR"
fi
$SUDO install -m 755 "$TMP/wipelock" "$INSTALL_DIR/wipelock"

say ""
say "✓ $("$INSTALL_DIR/wipelock" --version) installed to $INSTALL_DIR/wipelock"
case ":$PATH:" in
  *":$INSTALL_DIR:"*) ;;
  *) say "  Note: $INSTALL_DIR is not on your PATH. Add it to ~/.zshrc:"
     say "    export PATH=\"$INSTALL_DIR:\$PATH\"" ;;
esac
say ""
say "Next: run 'wipelock -t 30' once. It opens the Accessibility settings,"
say "where you enable your terminal app. Then reopen the terminal and you're set."
