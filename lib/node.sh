#!/usr/bin/env bash
# Shared Node.js (nvm + LTS + corepack + pnpm) helpers (compatible with bash and zsh)

# Resolve NVM_DIR and source nvm.sh into the current shell session if available.
load_nvm() {
  if [[ -d "$HOME/.nvm" ]]; then
    export NVM_DIR="$HOME/.nvm"
  else
    export NVM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvm"
  fi

  local restore_errexit=0
  case $- in
    *e*) restore_errexit=1 ;;
  esac
  set +e

  if [[ -s "$NVM_DIR/nvm.sh" ]]; then
    . "$NVM_DIR/nvm.sh"
  fi

  local has_nvm=1
  if command -v nvm &>/dev/null; then
    has_nvm=0
  fi

  [[ $restore_errexit -eq 1 ]] && set -e
  return $has_nvm
}

# Idempotently install nvm, Node.js LTS, corepack, and pnpm.
install_node_and_pnpm() {
  if [[ ! -d "$HOME/.nvm" && ! -d "${XDG_CONFIG_HOME:-$HOME/.config}/nvm" ]]; then
    echo "📦 Installing nvm..."
    unset NVM_DIR
    curl -fsSL https://raw.githubusercontent.com/nvm-sh/nvm/v0.41.0/install.sh | bash
  else
    echo "✅ nvm is already installed."
  fi

  if [[ -d "$HOME/.nvm" ]]; then
    export NVM_DIR="$HOME/.nvm"
  else
    export NVM_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/nvm"
  fi

  # Ensure corepack is automatically installed for any future Node.js versions
  mkdir -p "$NVM_DIR"
  if [[ ! -f "$NVM_DIR/default-packages" ]] || ! grep -qx "corepack" "$NVM_DIR/default-packages"; then
    echo "corepack" >> "$NVM_DIR/default-packages"
  fi

  # Temporarily disable set -e because nvm internals can return non-zero
  local restore_errexit=0
  case $- in
    *e*) restore_errexit=1 ;;
  esac
  set +e

  if [[ -s "$NVM_DIR/nvm.sh" ]]; then
    . "$NVM_DIR/nvm.sh"
  fi

  if ! command -v nvm &>/dev/null; then
    echo "❌ Error: nvm could not be loaded."
    [[ $restore_errexit -eq 1 ]] && set -e
    return 1
  fi

  if ! nvm ls 'lts/*' &>/dev/null; then
    echo "🟢 Installing latest stable Node.js (LTS)..."
    nvm install --lts
  else
    echo "✅ Node.js LTS is already installed."
  fi

  nvm use --lts
  nvm alias default 'lts/*'

  echo "Node.js version: $(node -v)"
  echo "npm version: $(npm -v)"

  [[ $restore_errexit -eq 1 ]] && set -e

  if ! command -v corepack &>/dev/null; then
    npm install -g corepack
  fi
  corepack enable pnpm

  if command -v pnpm &>/dev/null; then
    echo "✅ pnpm is installed and enabled ($(pnpm -v))."
  fi
}
