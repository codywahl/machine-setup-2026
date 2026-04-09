#!/usr/bin/env bash
# ── mac/setup.sh ──────────────────────────────────────────────────────────────
# Sets up a fresh macOS developer machine.
# Usage: bash mac/setup.sh [--personal]

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"

# ── Flags ─────────────────────────────────────────────────────────────────────
PERSONAL=false
for arg in "$@"; do
  case "$arg" in
    --personal) PERSONAL=true ;;
    *) printf "Unknown flag: %s\n" "$arg" >&2; exit 1 ;;
  esac
done

# ── Colors & symbols ──────────────────────────────────────────────────────────
RESET="\033[0m"
BOLD="\033[1m"
DIM="\033[2m"
CYAN="\033[36m"
GREEN="\033[32m"
YELLOW="\033[33m"
RED="\033[31m"
MAGENTA="\033[35m"

print_header() {
  printf "\n${BOLD}${MAGENTA}  🍎 Mac Machine Setup${RESET}\n"
  printf "${DIM}  Target: %s${RESET}\n" "$HOME"
  if $PERSONAL; then
    printf "${DIM}  Mode: personal${RESET}\n"
  else
    printf "${DIM}  Mode: work  (use --personal to include personal apps)${RESET}\n"
  fi
  printf "\n"
}

print_step()  { printf "  ${CYAN}›${RESET}  %s\n" "$1"; }
print_ok()    { printf "  ${GREEN}✔${RESET}  %s\n" "$1"; }
print_skip()  { printf "  ${YELLOW}⚠${RESET}  %s ${DIM}(already installed)${RESET}\n" "$1"; }
print_warn()  { printf "  ${YELLOW}⚠${RESET}  %s\n" "$1"; }
print_error() { printf "  ${RED}✖${RESET}  %s\n" "$1" >&2; }
print_done()  { printf "\n  ${BOLD}${GREEN}✔ Done!${RESET}\n\n"; }

# ── Guards ────────────────────────────────────────────────────────────────────
if [[ "$(uname -s)" != "Darwin" ]]; then
  print_error "This script is for macOS only. For Linux, run linux/setup.sh."
  exit 1
fi

# ── Header ────────────────────────────────────────────────────────────────────
print_header

printf "  This script will:\n"
printf "    • Install Homebrew if needed\n"
printf "    • Install packages from shared/Brewfile and mac/Brewfile\n"
printf "    • Set zsh as your default shell\n"
printf "    • Copy dotfiles to %s\n" "$HOME"
printf "    • Configure git\n"
printf "    • Install VSCode extensions\n"
if $PERSONAL; then
  printf "    • Install personal apps (Discord, Steam)\n"
fi
printf "\n"
read -rp "  Proceed? [y/N] " REPLY
printf "\n"
if [[ ! "$REPLY" =~ ^[Yy]$ ]]; then
  printf "  Aborted.\n"
  exit 0
fi
printf "\n"

# ── Helper: backup existing file, then copy ───────────────────────────────────
backup_and_copy() {
  local src="$1" dst="$2"
  if [[ -f "$dst" ]] && ! cmp -s "$src" "$dst"; then
    local bak="${dst}.bak.$(date +%Y%m%d%H%M%S)"
    mv "$dst" "$bak"
    print_warn "Backed up $(basename "$dst") → $(basename "$bak")"
  fi
  cp "$src" "$dst"
  print_ok "Copied $(basename "$src") → $dst"
}

# ── 1. Homebrew ───────────────────────────────────────────────────────────────
printf "  ${BOLD}Homebrew${RESET}\n"

if command -v brew &>/dev/null; then
  print_skip "Homebrew"
else
  print_step "Installing Homebrew..."
  /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  # Apple Silicon path; Intel path (/usr/local) is already in PATH
  if [[ -x "/opt/homebrew/bin/brew" ]]; then
    eval "$(/opt/homebrew/bin/brew shellenv)"
  fi
  print_ok "Homebrew installed"
fi

if ! command -v brew &>/dev/null; then
  print_error "brew not found after install. Check the output above."
  exit 1
fi

printf "\n"

# ── 2. Brewfiles ──────────────────────────────────────────────────────────────
printf "  ${BOLD}Brewfile${RESET}\n"

print_step "Installing shared formulas..."
brew bundle install --file="$REPO_ROOT/shared/Brewfile"
print_ok "Shared formulas installed"

print_step "Installing Mac casks..."
brew bundle install --file="$SCRIPT_DIR/Brewfile"
print_ok "Mac casks installed"

if $PERSONAL; then
  print_step "Installing personal apps..."
  brew bundle install --file="$REPO_ROOT/shared/Brewfile.personal"
  brew bundle install --file="$SCRIPT_DIR/Brewfile.personal"
  print_ok "Personal apps installed"
fi

printf "\n"

# ── 3. zsh completion permissions ────────────────────────────────────────────
printf "  ${BOLD}zsh completions${RESET}\n"

# zsh refuses to load completions from group-writable directories.
# Homebrew sometimes installs these with g+w, causing compinit warnings.
for d in "$(brew --prefix)/share/zsh" "$(brew --prefix)/share/zsh-completions"; do
  if [[ -d "$d" ]]; then
    chmod -R go-w "$d"
    print_ok "Fixed permissions: $d"
  fi
done

printf "\n"

# ── 4. Default shell → zsh ────────────────────────────────────────────────────
printf "  ${BOLD}Shell${RESET}\n"

ZSH_PATH="$(brew --prefix)/bin/zsh"
if [[ "$SHELL" == "$ZSH_PATH" ]]; then
  print_skip "zsh already the default shell"
else
  if ! grep -qF "$ZSH_PATH" /etc/shells; then
    echo "$ZSH_PATH" | sudo tee -a /etc/shells > /dev/null
  fi
  chsh -s "$ZSH_PATH"
  print_ok "Default shell set to $ZSH_PATH"
fi

printf "\n"

# ── 5. Dotfiles ───────────────────────────────────────────────────────────────
printf "  ${BOLD}Dotfiles${RESET}\n"

mkdir -p "$HOME/.config" "$HOME/Library/Application Support/Code/User"
backup_and_copy "$REPO_ROOT/dotfiles/.zshrc"              "$HOME/.zshrc"
backup_and_copy "$REPO_ROOT/dotfiles/starship.toml"       "$HOME/.config/starship.toml"
backup_and_copy "$REPO_ROOT/dotfiles/.gitignore_global"   "$HOME/.gitignore_global"
backup_and_copy "$REPO_ROOT/dotfiles/vscode-settings.json" "$HOME/Library/Application Support/Code/User/settings.json"

printf "\n"

# ── 6. Git config ─────────────────────────────────────────────────────────────
printf "  ${BOLD}Git${RESET}\n"

GIT_NAME="$(git config --global user.name 2>/dev/null || true)"
GIT_EMAIL="$(git config --global user.email 2>/dev/null || true)"

if [[ -z "$GIT_NAME" ]]; then
  read -rp "    Git user.name:  " GIT_NAME
fi
if [[ -z "$GIT_EMAIL" ]]; then
  read -rp "    Git user.email: " GIT_EMAIL
fi

git config --global user.name         "$GIT_NAME"
git config --global user.email        "$GIT_EMAIL"
git config --global core.editor       nano
git config --global core.excludesfile "$HOME/.gitignore_global"
git config --global init.defaultBranch main
git config --global pull.rebase       true

print_ok "Git configured for $GIT_NAME <$GIT_EMAIL>"

printf "\n"

# ── 7. VSCode extensions ──────────────────────────────────────────────────────
printf "  ${BOLD}VSCode extensions${RESET}\n"

# Homebrew cask installs VSCode as a .app but does not symlink `code` into PATH.
# Add the bundled CLI so the extension installer can find it.
VSCODE_CLI="/Applications/Visual Studio Code.app/Contents/Resources/app/bin"
if [[ -d "$VSCODE_CLI" ]] && ! command -v code &>/dev/null; then
  export PATH="$VSCODE_CLI:$PATH"
fi

if command -v code &>/dev/null; then
  INSTALLED_EXTS="$(code --list-extensions 2>/dev/null | tr '[:upper:]' '[:lower:]')"
  while IFS= read -r ext || [[ -n "$ext" ]]; do
    [[ "$ext" =~ ^#.*$ || -z "$ext" ]] && continue
    if echo "$INSTALLED_EXTS" | grep -qF "$(echo "$ext" | tr '[:upper:]' '[:lower:]')"; then
      print_skip "$ext"
    else
      if code --install-extension "$ext" --force &>/dev/null; then
        print_ok "$ext"
      else
        print_warn "$ext (install failed — check manually)"
      fi
    fi
  done < "$REPO_ROOT/shared/vscode-extensions.txt"
else
  print_warn "VSCode CLI (code) not found — extensions skipped. Install VSCode and re-run."
fi

printf "\n"

# ── Done ──────────────────────────────────────────────────────────────────────
print_done
printf "  ${DIM}Next steps:${RESET}\n"
printf "  ${DIM}  1. Restart your terminal for all changes to take effect${RESET}\n"
printf "  ${DIM}  2. Run 'nvm install --lts' to install Node${RESET}\n"
printf "\n"
