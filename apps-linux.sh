#!/usr/bin/env bash

# Install Linux desktop GUI applications (skipped on WSL and headless Linux hosts)

set -eo pipefail

# Load utilities
SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"

if ! is_linux; then
  echo "❌ Error: apps-linux.sh is only intended for Linux systems."
  exit 1
fi

if is_wsl || is_headless; then
  echo "ℹ️  WSL or headless Linux detected — skipping Linux desktop GUI apps."
  exit 0
fi

# Ensure curl is available before downloading installers
if ! command -v curl &>/dev/null; then
  echo "📦 Installing curl..."
  sudo apt update
  sudo apt install -y curl
fi

echo "🖥️  Installing Linux desktop applications..."

# 1. Google Chrome (official .deb is amd64-only)
if ! is_amd64; then
  echo "ℹ️  Skipping Google Chrome (amd64 only; detected $(get_arch))."
elif command -v google-chrome &>/dev/null; then
  echo "✅ Google Chrome is already installed."
else
  echo "🌐 Installing Google Chrome..."
  TMP_CHROME="/tmp/google-chrome-stable_current_amd64.deb"
  curl -fsSL https://dl.google.com/linux/direct/google-chrome-stable_current_amd64.deb -o "$TMP_CHROME"
  sudo apt install -y "$TMP_CHROME"
  rm -f "$TMP_CHROME"
fi

# 2. Visual Studio Code
if command -v code &>/dev/null; then
  echo "✅ Visual Studio Code is already installed."
else
  echo "💻 Installing Visual Studio Code..."
  sudo apt install -y wget gpg apt-transport-https
  wget -qO- https://packages.microsoft.com/keys/microsoft.asc | gpg --dearmor > /tmp/packages.microsoft.gpg
  sudo install -D -o root -g root -m 644 /tmp/packages.microsoft.gpg /usr/share/keyrings/microsoft.gpg
  rm -f /tmp/packages.microsoft.gpg
  echo "deb [arch=amd64,arm64,armhf signed-by=/usr/share/keyrings/microsoft.gpg] https://packages.microsoft.com/repos/code stable main" | sudo tee /etc/apt/sources.list.d/vscode.list > /dev/null
  sudo apt update
  sudo apt install -y code
fi

# 3. Spotify (amd64 only)
if ! is_amd64; then
  echo "ℹ️  Skipping Spotify (amd64 only; detected $(get_arch))."
elif command -v spotify &>/dev/null; then
  echo "✅ Spotify is already installed."
else
  echo "🎵 Installing Spotify..."
  if ! command -v gpg &>/dev/null; then
    sudo apt update
    sudo apt install -y gpg
  fi
  curl -fsSL https://download.spotify.com/debian/pubkey_5384CE82BA52C83A.asc | sudo gpg --dearmor --yes -o /etc/apt/trusted.gpg.d/spotify.gpg
  echo "deb https://repository.spotify.com stable non-free" | sudo tee /etc/apt/sources.list.d/spotify.list > /dev/null
  sudo apt update
  sudo apt install -y spotify-client
fi

echo "✨ Linux desktop applications setup completed!"
