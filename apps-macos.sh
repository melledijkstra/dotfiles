#!/usr/bin/env bash

# Install macOS applications and CLI tools not managed by Homebrew

set -eo pipefail

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"
source "$SOURCE_DIR/lib/node.sh"

load_homebrew

if ! is_macos; then
  echo "❌ Error: apps-macos.sh is only intended for macOS systems."
  exit 1
fi

echo "🚀 Installing standalone macOS applications & tools..."

# 1. Antigravity CLI (agy)
if command -v agy &>/dev/null; then
  echo "✅ Antigravity CLI (agy) is already installed."
else
  echo "🤖 Installing Antigravity CLI (agy)..."
  curl -fsSL https://antigravity.google/cli/install.sh | bash
fi

# 2. Node.js (via nvm) & pnpm (via Corepack)
install_node_and_pnpm

# 3. Ruby gems (Bundler & Jekyll) using Homebrew Ruby (never touch macOS system Ruby)
for ruby_bin in /opt/homebrew/opt/ruby/bin /usr/local/opt/ruby/bin; do
  if [[ -d "$ruby_bin" ]]; then
    export PATH="$ruby_bin:$PATH"
    gem_bin="$("$ruby_bin/gem" environment gemdir 2>/dev/null)/bin"
    [[ -d "$gem_bin" ]] && export PATH="$gem_bin:$PATH"
    break
  fi
done

if [[ "$(command -v gem || true)" == /opt/homebrew/* || "$(command -v gem || true)" == /usr/local/opt/ruby/* ]]; then
  if command -v bundle &>/dev/null && command -v jekyll &>/dev/null; then
    echo "✅ Ruby gems (bundler, jekyll) are already installed."
  else
    echo "💎 Installing Ruby gems (bundler, jekyll)..."
    gem install bundler jekyll
  fi
else
  echo "ℹ️  Homebrew Ruby not found — run brew.sh first to install ruby before bundler & jekyll."
fi

echo "✨ macOS applications and tools setup completed!"
