#!/usr/bin/env bash
# Shared OS detection and interactive helpers (compatible with bash and zsh)

# Detect the Operating System
get_os() {
    local os_type="${OSTYPE:-$(uname -s | tr '[:upper:]' '[:lower:]')}"
    case "$os_type" in
        darwin*)               echo "macos" ;;
        linux*)                echo "linux" ;;
        msys*|cygwin*|mingw*)  echo "windows" ;;
        *)                     echo "unknown" ;;
    esac
}

export PLATFORM="$(get_os)"

# Helper to check if it's macOS
is_macos() {
    [[ "$(get_os)" == "macos" ]]
}

# Helper to check if it's Linux
is_linux() {
    [[ "$(get_os)" == "linux" ]]
}

# Helper to check if running inside Windows Subsystem for Linux (WSL)
is_wsl() {
    is_linux && [[ -f /proc/version ]] && grep -qiE '(microsoft|wsl)' /proc/version 2>/dev/null
}

# Helper to check if it's native Windows (Git Bash / MSYS / Cygwin)
is_windows() {
    [[ "$(get_os)" == "windows" ]]
}

# Helper to check if it's Ubuntu (or Ubuntu/Debian-based)
is_ubuntu() {
    is_linux && [[ -f /etc/os-release ]] && grep -qiE '^ID(_LIKE)?=.*(ubuntu|debian)' /etc/os-release
}

# Add Homebrew to PATH in the current shell session on macOS if installed.
# Needed because child scripts (e.g. core.sh) cannot export PATH changes back to
# their parent shell on a fresh machine before ~/.zshrc is active.
load_homebrew() {
    is_macos || return 0
    if command -v brew &>/dev/null; then
        return 0
    fi
    if [[ -x "/opt/homebrew/bin/brew" ]]; then
        eval "$(/opt/homebrew/bin/brew shellenv)"
    elif [[ -x "/usr/local/bin/brew" ]]; then
        eval "$(/usr/local/bin/brew shellenv)"
    fi
}

# Read a line from /dev/tty when available so prompts work even when piped
read_tty() {
    local __var="$1"
    local __input=""
    if [[ -r /dev/tty ]]; then
        read -r __input < /dev/tty || true
    else
        read -r __input || true
    fi
    printf -v "$__var" '%s' "$__input"
}

# Interactive y/n prompt compatible with both bash and zsh.
# Reads from /dev/tty when available so it works even when piped via `curl ... | bash`.
ask_yes_no() {
    local prompt="$1"
    local reply=""
    printf "%s (y/n): " "$prompt"
    read_tty reply
    case "$reply" in
        [Yy]*) return 0 ;;
        *)     return 1 ;;
    esac
}

# Copy stdin to the system clipboard if a clipboard utility is available
copy_to_clipboard() {
    if is_macos && command -v pbcopy &>/dev/null; then
        pbcopy
        return 0
    elif command -v wl-copy &>/dev/null; then
        wl-copy
        return 0
    elif command -v xclip &>/dev/null; then
        xclip -selection clipboard
        return 0
    elif command -v xsel &>/dev/null; then
        xsel --clipboard --input
        return 0
    fi
    return 1
}
