#!/usr/bin/env bash

# Install desktop & workstation apt packages on Ubuntu/Debian
# (skipped on headless Linux hosts such as servers and Raspberry Pi OS Lite)

set -e

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"

if ! is_linux; then
  echo "❌ Error: apt-desktop.sh is only intended for Linux systems."
  exit 1
fi

if is_headless; then
  echo "ℹ️  Headless Linux detected — skipping desktop/workstation apt packages."
  exit 0
fi

echo "📦 Updating apt package index..."
sudo apt update

echo "🖥️  Installing desktop & workstation packages via apt..."

PACKAGES=(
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

sudo apt install -y "${PACKAGES[@]}"

# Clean up unused packages
sudo apt autoremove -y

echo "Finished desktop apt setup! 🎉"
