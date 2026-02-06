#!/usr/bin/env bash
# plannr setup: install pixi, pants, direnv, and atlas (SQL)

set -e

RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m'

CURL_OPTS=(--connect-timeout 10 --max-time 120 -fsSL)
FAILED=()

log()   { echo -e "${GREEN}[setup]${NC} $*"; }
warn()  { echo -e "${YELLOW}[setup]${NC} $*"; }
error() { echo -e "${RED}[setup]${NC} $*"; }

command_exists() { command -v "$1" &>/dev/null; }

# Ensure PATH includes common install locations for the duration of this script
add_to_path() {
  local dir="$1"
  [[ -d "$dir" ]] || return 0
  case ":$PATH:" in
    *":$dir:"*) ;;
    *) export PATH="$dir:$PATH" ;;
  esac
}

# --- prerequisites ---
check_prerequisites() {
  local missing=()

  if ! command_exists curl; then
    missing+=(curl)
  fi

  if [[ ${#missing[@]} -gt 0 ]]; then
    error "Missing required tools: ${missing[*]}"
    error "Install them first, e.g. on macOS: brew install ${missing[*]}"
    exit 1
  fi

  if ! curl -s --connect-timeout 3 -o /dev/null https://pixi.sh 2>/dev/null; then
    warn "Network may be unreachable. Installations might fail."
  fi

  mkdir -p "$HOME/.local/bin"
  if [[ ! -w "$HOME/.local/bin" ]]; then
    error "Cannot write to $HOME/.local/bin"
    exit 1
  fi

  add_to_path "$HOME/.local/bin"
  add_to_path "$HOME/.pixi/bin"
}

# --- OS/arch info (for debugging) ---
detect_platform() {
  case "$(uname -s)" in
    Darwin)  echo "darwin" ;;
    Linux)   echo "linux" ;;
    *)       echo "unknown" ;;
  esac
}

# Check if a tool is installed. Uses command_exists only—does NOT run the binary,
# since some tools (e.g. pants) trigger slow bootstrap on first run.
verify_installed() {
  local name="$1"
  local cmd="$2"

  if command_exists "$cmd"; then
    log "$name: already installed"
    return 0
  fi
  return 1
}

# Run a tool's version command to confirm it works (used after fresh install).
# Avoid for pants—its launcher triggers bootstrap which can hang.
check_version() {
  local cmd="$1"
  local version_flag="${2:---version}"
  "$cmd" $version_flag &>/dev/null
}

# --- pixi ---
install_pixi() {
  log "Checking pixi..."
  if verify_installed "pixi" "pixi"; then
    return 0
  fi

  log "Installing pixi..."
  if curl "${CURL_OPTS[@]}" https://pixi.sh/install.sh | sh; then
    add_to_path "$HOME/.pixi/bin"
    if check_version "pixi" "--version"; then
      log "pixi installed."
      return 0
    fi
  fi
  FAILED+=("pixi")
  warn "pixi installation may have failed. Check that $HOME/.pixi/bin is on your PATH."
  return 1
}

# --- pants ---
install_pants() {
  log "Checking pants..."
  if verify_installed "pants" "pants"; then
    return 0
  fi

  log "Installing pants..."
  if curl --proto '=https' --tlsv1.2 "${CURL_OPTS[@]}" \
    https://static.pantsbuild.org/setup/get-pants.sh | bash; then
    add_to_path "$HOME/.local/bin"
    if command_exists pants; then
      log "pants installed (first run may bootstrap—this can take a minute)."
      return 0
    fi
  fi
  FAILED+=("pants")
  warn "pants installation may have failed. Ensure $HOME/.local/bin is on your PATH."
  return 1
}

# --- direnv ---
install_direnv() {
  log "Checking direnv..."
  if verify_installed "direnv" "direnv"; then
    return 0
  fi

  if command_exists brew; then
    log "Installing direnv via Homebrew..."
    brew install -q direnv
  else
    log "Installing direnv..."
    curl "${CURL_OPTS[@]}" https://direnv.net/install.sh | bash
  fi

  add_to_path "$HOME/.local/bin"
  if check_version "direnv" "version"; then
    log "direnv installed."
    _print_direnv_hook
    return 0
  fi
  FAILED+=("direnv")
  warn "direnv installation may have failed."
  return 1
}

_print_direnv_hook() {
  local shell="bash"
  [[ -n "${ZSH_VERSION:-}" ]] && shell="zsh"
  [[ "$SHELL" == *fish* ]] && shell="fish"
  warn "Add to your shell config (~/.${shell}rc) if not present:"
  echo "  eval \"\$(direnv hook $shell)\""
}

# --- atlas (SQL) ---
install_atlas() {
  log "Checking atlas..."
  if verify_installed "atlas" "atlas"; then
    return 0
  fi

  if command_exists brew; then
    log "Installing atlas via Homebrew..."
    brew install -q ariga/tap/atlas
  else
    log "Installing atlas..."
    curl "${CURL_OPTS[@]}" https://atlasgo.sh | sh
  fi

  add_to_path "$HOME/.local/bin"
  if check_version "atlas" "version"; then
    log "atlas installed."
    return 0
  fi
  FAILED+=("atlas")
  warn "atlas installation may have failed. Atlas installer may use a different path—check its output."
  return 1
}

# --- main ---
main() {
  log "Installing development tools for plannr (platform: $(detect_platform))"
  check_prerequisites

  install_pixi || true
  install_pants || true
  install_direnv || true
  install_atlas || true

  if [[ ${#FAILED[@]} -gt 0 ]]; then
    error "Some installations failed: ${FAILED[*]}"
    error "Check the output above and ensure PATH includes ~/.local/bin and ~/.pixi/bin"
    exit 1
  fi

  log "Setup complete."
  log "Restart your shell or run: source ~/.zshrc  # or ~/.bashrc"
  log "If using direnv: run 'direnv allow' in the project root."
}

main "$@"
