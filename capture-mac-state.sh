#!/bin/bash

# Captures the current state of your Mac dev environment.
# Output: mac-state.txt in the same directory as this script.

OUTPUT="$(dirname "$0")/mac-state.txt"

# ── Colors & symbols ────────────────────────────────────────────────
RESET="\033[0m"
BOLD="\033[1m"
DIM="\033[2m"
CYAN="\033[36m"
GREEN="\033[32m"
YELLOW="\033[33m"
MAGENTA="\033[35m"

PASS="✔"
SKIP="⚠"

# ── Progress bar ─────────────────────────────────────────────────────
step=0
total=9

progress() {
  step=$((step + 1))
  local filled=$(( step * 20 / total ))
  local empty=$(( 20 - filled ))
  local bar="["
  for ((i=0; i<filled; i++)); do bar+="█"; done
  for ((i=0; i<empty; i++)); do bar+="░"; done
  bar+="]"
  local pct=$(( step * 100 / total ))
  printf "\r  ${CYAN}%s${RESET} ${DIM}%3d%%${RESET}  %s%-25s" "$bar" "$pct" "$1" " " > /dev/tty
}

ok()   { printf " ${GREEN}${PASS}${RESET}\n" > /dev/tty; }
warn() { printf " ${YELLOW}${SKIP} %s${RESET}\n" "$1" > /dev/tty; }

# ── Redact secrets ───────────────────────────────────────────────────
redact() {
  sed -E \
    's/(export [A-Z_]*TOKEN[A-Z_]*=).*/\1[REDACTED]/g
     s/(export [A-Z_]*SECRET[A-Z_]*=).*/\1[REDACTED]/g
     s/(export [A-Z_]*PASSWORD[A-Z_]*=).*/\1[REDACTED]/g
     s/(export [A-Z_]*KEY[A-Z_]*=).*/\1[REDACTED]/g'
}

# ── Header ───────────────────────────────────────────────────────────
printf "\n${BOLD}${MAGENTA}  🍎 Mac State Capture${RESET}\n" > /dev/tty
printf "${DIM}  Writing to: %s${RESET}\n\n" "$OUTPUT" > /dev/tty

# ── Capture (stdout → file, progress → /dev/tty) ─────────────────────
{

  progress "Brewfile"
  echo "=== Brewfile ==="
  if brew bundle dump --describe --file=- 2>/dev/null; then ok
  else warn "Homebrew not found"; echo "Homebrew not found or brew bundle failed"
  fi

  progress ".zshrc"
  echo ""; echo "=== .zshrc ==="
  if [ -f ~/.zshrc ]; then redact < ~/.zshrc; ok
  else warn "not found"; echo "~/.zshrc not found"
  fi

  progress ".zshenv"
  echo ""; echo "=== .zshenv ==="
  if [ -f ~/.zshenv ]; then redact < ~/.zshenv; ok
  else warn "not found"; echo "~/.zshenv not found"
  fi

  progress ".zprofile"
  echo ""; echo "=== .zprofile ==="
  if [ -f ~/.zprofile ]; then redact < ~/.zprofile; ok
  else warn "not found"; echo "~/.zprofile not found"
  fi

  progress "starship.toml"
  echo ""; echo "=== starship.toml ==="
  if [ -f ~/.config/starship.toml ]; then cat ~/.config/starship.toml; ok
  else warn "not found"; echo "~/.config/starship.toml not found"
  fi

  progress "VSCode extensions"
  echo ""; echo "=== VSCode Extensions ==="
  if code --list-extensions 2>/dev/null; then ok
  else warn "code CLI not found"; echo "VSCode CLI (code) not found"
  fi

  progress "Node / NVM"
  echo ""; echo "=== Node Version Manager ==="
  if nvm list 2>/dev/null; then ok
  elif fnm list 2>/dev/null; then ok
  else
    warn "nvm/fnm not sourced"
    echo "nvm/fnm not sourced, falling back to node --version"
    node --version 2>/dev/null || echo "node not found"
  fi

  progress "Git config"
  echo ""; echo "=== Git Global Config ==="
  if git config --global --list 2>/dev/null; then ok
  else warn "not found"; echo "git not found or no global config"
  fi

  progress "PATH binaries"
  echo ""; echo "=== /usr/local/bin ==="
  ls /usr/local/bin 2>/dev/null || echo "Directory not found"
  echo ""; echo "=== /opt/homebrew/bin ==="
  ls /opt/homebrew/bin 2>/dev/null || echo "Directory not found"
  ok

} > "$OUTPUT"

printf "\n\n  ${BOLD}${GREEN}${PASS} Done!${RESET}  ${DIM}%s${RESET}\n\n" "$OUTPUT" > /dev/tty