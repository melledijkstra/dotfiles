#!/usr/bin/env bash

# Install Linux CLI developer tools (works on desktop, WSL, and headless/ARM64 hosts)

set -eo pipefail

# Load utilities
SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"
source "$SOURCE_DIR/lib/node.sh"

if ! is_linux; then
  echo "❌ Error: tools-linux.sh is only intended for Linux systems."
  exit 1
fi

# Ensure curl is available before downloading installers
if ! command -v curl &>/dev/null; then
  echo "📦 Installing curl..."
  sudo apt update
  sudo apt install -y curl
fi

echo "🛠️  Installing Linux CLI dev tools..."

# 1. Antigravity CLI (agy)
export PATH="$HOME/.antigravity/bin:$HOME/.local/bin:$PATH"
if command -v agy &>/dev/null; then
  echo "✅ Antigravity CLI (agy) is already installed."
else
  echo "🤖 Installing Antigravity CLI (agy)..."
  curl -fsSL https://antigravity.google/cli/install.sh | bash
fi

# 2. Node.js & pnpm
# On headless hosts (e.g. Raspberry Pi) where system Node.js is already provisioned
# (such as via NodeSource for systemd services), keep system Node to avoid conflicting
# with an extra nvm-managed installation.
if is_headless && command -v node &>/dev/null && [[ ! -d "$HOME/.nvm" && ! -d "${XDG_CONFIG_HOME:-$HOME/.config}/nvm" ]]; then
  echo "✅ System Node.js is already installed ($(node -v)) — skipping nvm on headless host."
else
  install_node_and_pnpm
fi

# 3. GitHub CLI (gh)
if command -v gh &>/dev/null; then
  echo "✅ GitHub CLI (gh) is already installed."
else
  echo "🐙 Installing GitHub CLI (gh)..."
  sudo mkdir -p -m 755 /etc/apt/keyrings
  curl -fsSL https://cli.github.com/packages/githubcli-archive-keyring.gpg | sudo tee /etc/apt/keyrings/githubcli-archive-keyring.gpg > /dev/null
  sudo chmod go+r /etc/apt/keyrings/githubcli-archive-keyring.gpg
  sudo mkdir -p -m 755 /etc/apt/sources.list.d
  echo "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/githubcli-archive-keyring.gpg] https://cli.github.com/packages stable main" | sudo tee /etc/apt/sources.list.d/github-cli.list > /dev/null
  sudo apt update
  sudo apt install -y gh
fi

# 4. SOPS (Secrets OPerationS) — installed from official GitHub releases
# See: https://github.com/getsops/sops/releases
if command -v sops &>/dev/null; then
  echo "✅ SOPS is already installed ($(sops --version 2>&1 | head -n 1))."
else
  echo "🔐 Installing SOPS..."
  SOPS_ARCH="$(dpkg --print-architecture)"
  SOPS_VERSION="$(curl -fsSL https://api.github.com/repos/getsops/sops/releases/latest | grep -oE '"tag_name":[[:space:]]*"[^"]+"' | head -n 1 | cut -d'"' -f4)"
  TMP_SOPS="$(mktemp)"
  curl -fsSL "https://github.com/getsops/sops/releases/download/${SOPS_VERSION}/sops-${SOPS_VERSION}.linux.${SOPS_ARCH}" -o "$TMP_SOPS"
  sudo install -m 755 "$TMP_SOPS" /usr/local/bin/sops
  rm -f "$TMP_SOPS"
fi

# 5. Ruby gems (Bundler & Jekyll)
if command -v gem &>/dev/null; then
  if command -v bundle &>/dev/null && command -v jekyll &>/dev/null; then
    echo "✅ Ruby gems (bundler, jekyll) are already installed."
  else
    echo "💎 Installing Ruby gems (bundler, jekyll)..."
    sudo gem install bundler jekyll
  fi
else
  echo "ℹ️  'gem' not found — install ruby-full via apt-desktop.sh first to set up bundler & jekyll."
fi

echo "✨ Linux CLI dev tools setup completed!"
