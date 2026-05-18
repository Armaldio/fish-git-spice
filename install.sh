#!/usr/bin/env bash
set -e

# Detect Operating System
OS="$(uname -s | tr '[:upper:]' '[:lower:]')"
case "$OS" in
  linux)  OS="linux" ;;
  darwin) OS="darwin" ;;
  *)      echo "❌ Unsupported OS: $OS" >&2; exit 1 ;;
esac

# Detect Architecture
ARCH="$(uname -m)"
case "$ARCH" in
  x86_64|amd64)   ARCH="amd64" ;;
  arm64|aarch64)  ARCH="arm64" ;;
  *)              echo "❌ Unsupported architecture: $ARCH" >&2; exit 1 ;;
esac

# Allow specifying a version via argument or environment variable (default: latest)
VERSION="${1:-${VERSION:-latest}}"

# Binary asset name
BINARY_NAME="git-spice-status-${OS}-${ARCH}"

# Formulate download URL based on version tag
if [ "$VERSION" = "latest" ]; then
  DOWNLOAD_URL="https://github.com/armaldio/fish-git-spice/releases/latest/download/${BINARY_NAME}"
  DISPLAY_VERSION="latest release"
else
  # Ensure version tag starts with 'v' if they provided numbers (e.g. 1.0.0 -> v1.0.0)
  if [[ "$VERSION" =~ ^[0-9] ]]; then
    VERSION="v$VERSION"
  fi
  DOWNLOAD_URL="https://github.com/armaldio/fish-git-spice/releases/download/${VERSION}/${BINARY_NAME}"
  DISPLAY_VERSION="${VERSION}"
fi

# Determine target installation directory
if [ -w "/usr/local/bin" ]; then
  TARGET_DIR="/usr/local/bin"
else
  TARGET_DIR="$HOME/.local/bin"
  mkdir -p "$TARGET_DIR"
fi

echo "🌶️  Installing git-spice-status..."
echo "🖥️  Detected OS: $OS, Architecture: $ARCH"
echo "📥 Downloading version: $DISPLAY_VERSION..."

# Download binary
TMP_BIN="/tmp/git-spice-status"
if ! curl -fsSL -o "$TMP_BIN" "$DOWNLOAD_URL"; then
  echo "❌ Error: Failed to download binary. Please ensure GitHub Releases are available." >&2
  exit 1
fi

chmod +x "$TMP_BIN"

# Move to target directory
echo "🚚 Installing to $TARGET_DIR/git-spice-status..."
mv "$TMP_BIN" "$TARGET_DIR/git-spice-status"

echo "✨ git-spice-status binary installed successfully to $TARGET_DIR/git-spice-status!"
if [[ ":$PATH:" != *":$TARGET_DIR:"* ]]; then
  echo "⚠️  Warning: $TARGET_DIR is not in your PATH. Please add it to your shell configuration."
fi

echo ""
echo "🚀 Next Steps to Enable in Your Starship Prompt:"
echo "--------------------------------------------------"
echo "Configure your ~/.config/starship.toml:"
echo "   "
echo "1. Add the custom module block to the bottom:"
echo "   [custom.git_spice]"
echo "   command = \"git-spice-status\""
echo "   when = \"true\""
echo "   format = \"[\$output](\$style) \""
echo "   style = \"bold red\""
echo ""
echo "2. Place \${custom.git_spice} directly after \$git_branch inside"
echo "   your top-level format list at the very top of your starship.toml:"
echo "   format = \"\"\"... \$git_branch\\\${custom.git_spice}\$git_status ...\"\"\""
echo "--------------------------------------------------"
