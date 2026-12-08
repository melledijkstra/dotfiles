#!/usr/bin/env bash

# Set up SSH keys and GitHub SSH authentication across macOS and Linux.
# Idempotent: skips setup if ~/.ssh/id_ed25519 already authenticates with GitHub.
# Supports generating a new Ed25519 key, restoring an existing key, adding to
# ssh-agent / macOS Keychain, and uploading the public key to GitHub (via `gh` or clipboard).

set -eo pipefail

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"

# Ensure Homebrew binaries (e.g. gh) are in PATH on macOS
load_homebrew

SSH_DIR="$HOME/.ssh"
KEY_PATH="${SSH_KEY_PATH:-$SSH_DIR/id_ed25519}"
PUB_KEY_PATH="${KEY_PATH}.pub"

# Verify whether SSH authentication to GitHub succeeds non-interactively
test_github_ssh() {
  local output
  # GitHub returns exit code 1 on successful auth ("successfully authenticated, but GitHub does not provide shell access")
  output="$(ssh -o BatchMode=yes -o ConnectTimeout=10 -o StrictHostKeyChecking=accept-new -T git@github.com 2>&1 || true)"
  echo "$output" | grep -qi "successfully authenticated"
}

# Ensure strict key permissions and load the key into ssh-agent (and macOS Keychain)
add_key_to_agent() {
  chmod 600 "$KEY_PATH"
  [[ -f "$PUB_KEY_PATH" ]] && chmod 644 "$PUB_KEY_PATH"

  if [[ -z "${SSH_AUTH_SOCK:-}" ]]; then
    eval "$(ssh-agent -s)" >/dev/null
  fi

  if is_macos; then
    ssh-add --apple-use-keychain "$KEY_PATH" 2>/dev/null || ssh-add "$KEY_PATH"
  else
    ssh-add "$KEY_PATH"
  fi
}

remind_work_key() {
  if [[ -f "$SOURCE_DIR/config/repos/work.txt" && ! -f "$SSH_DIR/id_ed25519_work" ]]; then
    echo "ℹ️  Note: config/repos/work.txt exists, but ~/.ssh/id_ed25519_work was not found."
    echo "   Work repositories under ~/work require ~/.ssh/id_ed25519_work (see ~/.ssh/config)."
  fi
}

echo "🔑 Checking SSH key & GitHub authentication..."

mkdir -p "$SSH_DIR"
chmod 700 "$SSH_DIR"

# 1. Fast path: key already exists and authenticates with GitHub
if [[ -f "$KEY_PATH" ]] && test_github_ssh; then
  echo "✅ SSH key ($KEY_PATH) is already configured and authenticated with GitHub."
  remind_work_key
  exit 0
fi

# 2. Ensure a private key exists at $KEY_PATH
if [[ ! -f "$KEY_PATH" ]]; then
  echo "⚠️  No personal SSH key found at $KEY_PATH."
  echo "   An SSH key is required to clone private repositories."
  echo ""
  echo "   How would you like to proceed?"
  echo "     1) Generate a new Ed25519 SSH key ($KEY_PATH)"
  echo "     2) Restore an existing key manually into $KEY_PATH now"
  echo "     3) Skip SSH setup for now"
  printf "   Choose an option [1/2/3]: "
  choice=""
  read_tty choice

  case "$choice" in
    1)
      default_email="$(git config --get user.email 2>/dev/null || true)"
      if [[ -n "$default_email" ]]; then
        printf "   Email for SSH key comment [%s]: " "$default_email"
      else
        printf "   Email for SSH key comment: "
      fi
      key_email=""
      read_tty key_email
      key_email="${key_email:-$default_email}"

      if [[ -n "$key_email" ]]; then
        ssh-keygen -t ed25519 -C "$key_email" -f "$KEY_PATH"
      else
        ssh-keygen -t ed25519 -f "$KEY_PATH"
      fi
      ;;
    2)
      echo ""
      echo "   Copy your existing private key to: $KEY_PATH"
      echo "   (e.g. from your password manager or another machine)"
      printf "   Press Enter once $KEY_PATH is in place: "
      _pause=""
      read_tty _pause

      if [[ ! -f "$KEY_PATH" ]]; then
        echo "⚠️  $KEY_PATH still not found — skipping SSH setup for now."
        echo "   Run ./ssh.sh again once your key is restored."
        exit 0
      fi
      ;;
    *)
      echo "⏭️  Skipping SSH setup. Run ./ssh.sh later before cloning private repositories."
      exit 0
      ;;
  esac
fi

# Regenerate .pub if the user only restored the private key
if [[ ! -f "$PUB_KEY_PATH" ]]; then
  chmod 600 "$KEY_PATH"
  ssh-keygen -y -f "$KEY_PATH" > "$PUB_KEY_PATH"
fi

# 3. Add key to ssh-agent / macOS Keychain
echo "🔐 Adding $KEY_PATH to ssh-agent..."
add_key_to_agent || echo "⚠️  Could not add $KEY_PATH to ssh-agent (you can run 'ssh-add $KEY_PATH' manually)."

# 4. Check if the key already authenticates with GitHub (e.g. restored existing key)
if test_github_ssh; then
  echo "✅ GitHub SSH authentication verified!"
  remind_work_key
  exit 0
fi

# 5. Register the public key with GitHub
echo ""
echo "🐙 Your SSH key is not yet authorized on GitHub."

KEY_TITLE="$(hostname -s 2>/dev/null || hostname)"

if command -v gh &>/dev/null && ask_yes_no "   Upload public key to GitHub automatically using GitHub CLI (gh)?"; then
  if ! gh auth status &>/dev/null; then
    echo "   Logging into GitHub CLI..."
    gh auth login -p ssh -w || true
  fi

  # gh auth login may have already uploaded the SSH key; re-test before calling gh ssh-key add
  if ! test_github_ssh; then
    if ! gh ssh-key add "$PUB_KEY_PATH" --title "$KEY_TITLE" 2>/dev/null; then
      echo "   ℹ️  Refreshing GitHub CLI token with 'admin:public_key' scope..."
      if gh auth refresh -h github.com -s admin:public_key; then
        gh ssh-key add "$PUB_KEY_PATH" --title "$KEY_TITLE" || true
      fi
    fi
  fi
fi

# Fallback to manual copy/paste if still not authenticated
if ! test_github_ssh; then
  echo ""
  echo "📋 Add this public key to GitHub: https://github.com/settings/ssh/new"
  echo "------------------------------------------------------------------------"
  cat "$PUB_KEY_PATH"
  echo "------------------------------------------------------------------------"
  if copy_to_clipboard < "$PUB_KEY_PATH"; then
    echo "✅ Public key copied to clipboard!"
  fi
  printf "   Press Enter after adding the key to GitHub (or type 's' to skip): "
  confirm=""
  read_tty confirm

  if [[ "$confirm" != "s" && "$confirm" != "S" ]]; then
    if test_github_ssh; then
      echo "✅ GitHub SSH authentication verified!"
    else
      echo "⚠️  GitHub SSH authentication still failed."
      echo "   Verify with 'ssh -T git@github.com' or re-run ./ssh.sh later."
    fi
  fi
else
  echo "✅ GitHub SSH authentication verified!"
fi

remind_work_key
