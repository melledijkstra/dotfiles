#!/usr/bin/env bash

# Setup AI Agent Skills & Antigravity Plugins across macOS and Linux:
# - Installs global agent skills via `npx skills` into ~/.agents/skills
# - Installs Antigravity plugins via `agy plugin install` (public IDs only; no secrets/accounts)

set -eo pipefail

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"
source "$SOURCE_DIR/lib/node.sh"

load_homebrew

echo "🤖 Setting up AI agent skills & Antigravity plugins..."

# ------------------------------------------------------------------------------
# 1. Agent Skills (npx skills)
# ------------------------------------------------------------------------------
is_skill_installed() {
  local sentinel="$1"
  local lock_file="$HOME/.agents/.skill-lock.json"

  if [[ -d "$HOME/.agents/skills/$sentinel" ]]; then
    return 0
  fi

  if [[ -f "$lock_file" ]]; then
    if command -v jq &>/dev/null; then
      jq -e --arg s "$sentinel" '.skills | has($s)' "$lock_file" &>/dev/null && return 0
    else
      grep -q "\"$sentinel\"" "$lock_file" && return 0
    fi
  fi

  return 1
}

install_agent_skills() {
  if ! command -v npx &>/dev/null; then
    load_nvm || true
  fi

  if ! command -v npx &>/dev/null; then
    echo "ℹ️  Skipping agent skills because 'npx' is not available."
    echo "   Run apps-macos.sh (macOS) or tools-linux.sh (Linux) first to install Node.js."
    return 0
  fi

  # Format: "<package-spec>|<sentinel-skill-name>"
  local skill_packs=(
    "mattpocock/skills|tdd"
    "pbakaus/impeccable@impeccable|impeccable"
    "intertwine/sops-encrypted-envs-mac@sops-age-env-migration|sops-age-env-migration"
    "vercel-labs/skills@find-skills|find-skills"
  )

  echo "🧠 Checking and installing agent skills..."
  local entry spec sentinel
  for entry in "${skill_packs[@]}"; do
    spec="${entry%%|*}"
    sentinel="${entry##*|}"
    if is_skill_installed "$sentinel"; then
      echo "  [✓] $spec is already installed"
    else
      echo "  [+] Installing $spec..."
      # Target only the neutral 'universal' agent (~/.agents/skills) so skills are not
      # fanned out across every coding harness (without -a, `-y` installs to all agents).
      npx --yes skills add "$spec" -g -a universal -y || echo "  [!] Failed to install $spec"
    fi
  done
}

# ------------------------------------------------------------------------------
# 2. Antigravity Plugins (agy plugin)
# ------------------------------------------------------------------------------
install_antigravity_plugins() {
  export PATH="$HOME/.antigravity/bin:$HOME/.local/bin:$PATH"

  if ! command -v agy &>/dev/null; then
    echo "ℹ️  Skipping Antigravity plugins because 'agy' is not available."
    echo "   Run apps-macos.sh (macOS) or tools-linux.sh (Linux) first."
    return 0
  fi

  # Public plugin@marketplace identifiers only (never store auth/tokens here)
  local plugins=(
    "chrome-devtools-plugin@antigravity-plugins-official"
    "gdrive@antigravity-plugins-official"
    "gemini-api@antigravity-plugins-official"
    "gsheets@antigravity-plugins-official"
    "notion@antigravity-plugins-partners"
    "sonarqube@antigravity-plugins-partners"
  )

  echo "🔌 Checking and installing Antigravity plugins..."
  local installed_json installed_names
  installed_json="$(agy plugin list --json 2>/dev/null || true)"
  if command -v jq &>/dev/null && [[ -n "$installed_json" ]]; then
    installed_names="$(echo "$installed_json" | jq -r '.[].name' 2>/dev/null || true)"
  else
    installed_names="$(echo "$installed_json" | grep -oE '"name":[[:space:]]*"[^"]+"' | cut -d'"' -f4 || true)"
  fi

  local entry name
  for entry in "${plugins[@]}"; do
    name="${entry%%@*}"
    if echo "$installed_names" | grep -qx "$name"; then
      echo "  [✓] $name is already installed"
    else
      echo "  [+] Installing $entry..."
      agy plugin install "$entry" || echo "  [!] Failed to install $entry"
    fi
  done

  echo "ℹ️  Note: Plugins using OAuth/accounts (gdrive, gsheets, notion, sonarqube) require signing in inside Antigravity on a new machine."
}

install_agent_skills
install_antigravity_plugins

echo "✨ Agent skills & Antigravity plugins setup completed!"
