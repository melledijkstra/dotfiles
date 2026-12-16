#!/usr/bin/env bash

# Install essential applications & tools using Homebrew

set -e

SOURCE_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
source "$SOURCE_DIR/lib/os.sh"

if ! is_macos; then
  echo "❌ Error: brew.sh is only intended for macOS systems."
  exit 1
fi

# Ensure core prerequisites (Xcode CLT, Homebrew, git, curl, zsh, stow, Oh My Zsh) are installed
bash "$SOURCE_DIR/core.sh"

# Ensure Homebrew is in PATH for current session (core.sh runs in a subshell)
load_homebrew

# Make sure we’re using the latest Homebrew.
brew update

# Upgrade any already-installed formulae.
brew upgrade

# Save Homebrew’s installed location.
BREW_PREFIX=$(brew --prefix)

# Install from Brewfile
echo "Installing Homebrew packages from Brewfile... 🚀"

# > 💡 vital package for this dotfiles setup
# > `stow` is used for managing symlinks of dotfiles from the repository
# > to the home directory.
brew install stow

brew bundle install --file="$SOURCE_DIR/Brewfile"

# Register Homebrew's Docker CLI plugins directory in ~/.docker/config.json so
# `docker compose` and `docker buildx` work out of the box on Apple Silicon.
DOCKER_CLI_PLUGINS_DIR="${BREW_PREFIX}/lib/docker/cli-plugins"
if command -v docker &>/dev/null && command -v jq &>/dev/null && [[ -d "$DOCKER_CLI_PLUGINS_DIR" ]]; then
  DOCKER_CONFIG_DIR="$HOME/.docker"
  DOCKER_CONFIG_FILE="$DOCKER_CONFIG_DIR/config.json"
  mkdir -p "$DOCKER_CONFIG_DIR"
  if [[ ! -s "$DOCKER_CONFIG_FILE" ]]; then
    jq -n --arg dir "$DOCKER_CLI_PLUGINS_DIR" '{cliPluginsExtraDirs: [$dir]}' > "$DOCKER_CONFIG_FILE"
    echo "🐳 Configured Docker CLI plugins directory in $DOCKER_CONFIG_FILE."
  elif ! jq -e --arg dir "$DOCKER_CLI_PLUGINS_DIR" '(.cliPluginsExtraDirs // []) | index($dir) != null' "$DOCKER_CONFIG_FILE" &>/dev/null; then
    DOCKER_CONFIG_TMP="$(mktemp "${DOCKER_CONFIG_DIR}/config.json.XXXXXX")"
    jq --arg dir "$DOCKER_CLI_PLUGINS_DIR" '.cliPluginsExtraDirs = ((.cliPluginsExtraDirs // []) + [$dir] | unique)' "$DOCKER_CONFIG_FILE" > "$DOCKER_CONFIG_TMP"
    mv "$DOCKER_CONFIG_TMP" "$DOCKER_CONFIG_FILE"
    echo "🐳 Added $DOCKER_CLI_PLUGINS_DIR to cliPluginsExtraDirs in $DOCKER_CONFIG_FILE."
  fi
fi

# Add `gsha256sum` as `sha256sum` for compatibility with GNU tools.
# Part of `coreutils` installation (might be needed for gpg signing).
# ln -s "${BREW_PREFIX}/bin/gsha256sum" "${BREW_PREFIX}/bin/sha256sum"

# TODO: Move the below tools to the Brewfile and use `brew bundle` instead

# Install some other useful utilities like `sponge`.
# brew install moreutils

# Install GNU `find`, `locate`, `updatedb`, and `xargs`, `g`-prefixed.
# brew install findutils

# Install GNU `sed`, overwriting the built-in `sed`.
# brew install gnu-sed --with-default-names

# Install `wget` with IRI support.
# brew install wget --with-iri

# Install GnuPG to enable PGP-signing commits.
# brew install gnupg

# Install more recent versions of some macOS tools.
# brew install vim --with-override-system-vi
# brew install grep
# brew install openssh
# brew install screen
# brew install gmp

# Install font tools.
# brew tap bramstein/webfonttools
# brew install sfnt2woff
# brew install sfnt2woff-zopfli
# brew install woff2

# Install some CTF tools; see https://github.com/ctfs/write-ups.
# brew install aircrack-ng
# brew install bfg
# brew install binutils
# brew install binwalk
# brew install cifer
# brew install dex2jar
# brew install dns2tcp
# brew install fcrackzip
# brew install foremost
# brew install hashpump
# brew install hydra
# brew install john
# brew install knock
# brew install netpbm
# brew install nmap
# brew install pngcheck
# brew install socat
# brew install sqlmap
# brew install tcpflow
# brew install tcpreplay
# brew install tcptrace
# brew install ucspi-tcp # `tcpserver` etc.
# brew install xpdf
# brew install xz

# Install other useful binaries.
# brew install ack
# brew install exiv2
# brew install git
# brew install git-lfs
# brew install gs
# brew install imagemagick --with-webp
# brew install lua
# brew install lynx
# brew install p7zip
# brew install pigz
# brew install pv
# brew install rename
# brew install rlwrap
# brew install ssh-copy-id
# brew install tree
# brew install vbindiff
# brew install zopfli

# Remove outdated versions from the cellar.
brew cleanup

echo "Finished Homebrew setup! 🎉"

# Switch to using brew-installed zsh as default shell if it's not already the user's login shell.
CURRENT_SHELL="$(dscl . -read "/Users/$USER" UserShell 2>/dev/null | awk '{print $2}')"
CURRENT_SHELL="${CURRENT_SHELL:-$SHELL}"
ZSH_PATH="$(command -v zsh)"
if [[ -n "$ZSH_PATH" && "$CURRENT_SHELL" != "$ZSH_PATH" ]]; then
  echo "Switching default shell to zsh ($ZSH_PATH)... 🐚"
  if [[ -f /etc/shells ]] && ! grep -qx "$ZSH_PATH" /etc/shells; then
    echo "$ZSH_PATH" | sudo tee -a /etc/shells >/dev/null
  fi
  # For m1 macs:
  chsh -s "$ZSH_PATH"
  # For intel macs:
  # chsh -s /usr/local/bin/zsh
  # macOS High Sierra and older:
  # chsh -s /bin/zsh
fi

# If you get an error for non-stadard shell you can try running first
# sudo sh -c "echo $(which zsh) >> /etc/shells"
