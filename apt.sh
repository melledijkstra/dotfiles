#!/usr/bin/env bash

# Install essential applications & tools on Ubuntu/Debian using apt

set -e

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"

# Ensure core prerequisites (git, curl, zsh, stow, Oh My Zsh) are installed
bash "$SOURCE_DIR/core.sh"

echo "📦 Updating apt package index and upgrading installed packages..."
sudo apt update
sudo apt upgrade -y

echo "🚀 Installing packages via apt..."

PACKAGES=(
  # Shell & Dotfiles management
  zsh
  stow
  curl

  # Git
  git
  git-lfs

  # Core CLI & Build Tools
  build-essential
  jq
  python3
  tree

  # Secrets Management (sops is installed from GitHub releases via tools-linux.sh)
  age
  direnv

  # Containers
  # docker.io # for now disabled
)

# Heavier workstation & desktop packages (skipped on headless servers / Raspberry Pi OS Lite)
if is_headless; then
  echo "ℹ️  Headless Linux detected — skipping heavy workstation/desktop apt packages."
else
  PACKAGES+=(
    # File Processing
    ffmpeg
    gifsicle
    libimage-exiftool-perl

    # Workstation Development Tools & Fonts
    golang-go
    libnss3-tools
    mkcert
    ruby-full
    fonts-firacode

    # Desktop Notifications (used by Looper system.notify)
    libnotify-bin
  )
fi

sudo apt install -y "${PACKAGES[@]}"

# Clean up unused packages
sudo apt autoremove -y

echo "Finished apt setup! 🎉"
