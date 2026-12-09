#!/usr/bin/env bash

# Install essential CLI applications & tools on Ubuntu/Debian using apt
# (works on both desktop and headless Linux hosts; see apt-desktop.sh for workstation/desktop packages)

set -e

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Ensure core prerequisites (git, curl, zsh, stow, Oh My Zsh) are installed
bash "$SOURCE_DIR/core.sh"

echo "📦 Updating apt package index and upgrading installed packages..."
sudo apt update
sudo apt upgrade -y

echo "🚀 Installing CLI packages via apt..."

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

sudo apt install -y "${PACKAGES[@]}"

# Clean up unused packages
sudo apt autoremove -y

echo "Finished apt setup! 🎉"
