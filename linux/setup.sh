#!/usr/bin/env bash
# ── linux/setup.sh ────────────────────────────────────────────────────────────
# Sets up a fresh Linux (Pop!_OS / apt-based) developer machine.
# Usage: bash linux/setup.sh [--personal]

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
  printf "\n${BOLD}${MAGENTA}  🐧 Linux Machine Setup${RESET}\n"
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
if [[ "$(uname -s)" != "Linux" ]]; then
  print_error "This script is for Linux only. For macOS, run mac/setup.sh."
  exit 1
fi

if ! command -v apt-get &>/dev/null; then
  print_error "apt-get not found. This script requires a Debian/Ubuntu-based system."
  exit 1
fi

# ── Header ────────────────────────────────────────────────────────────────────
print_header

printf "  This script will:\n"
printf "    • Install apt packages\n"
printf "    • Install Homebrew and packages from shared/Brewfile\n"
printf "    • Set zsh as your default shell\n"
printf "    • Copy dotfiles to %s\n" "$HOME"
printf "    • Configure git\n"
printf "    • Install VSCode, gcloud, and extensions\n"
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

# ── 1. apt packages ───────────────────────────────────────────────────────────
printf "  ${BOLD}apt packages${RESET}\n"

print_step "Updating package index..."
sudo apt-get update -qq
print_ok "Package index updated"

MISSING_APT=()
while IFS= read -r pkg || [[ -n "$pkg" ]]; do
  [[ "$pkg" =~ ^#.*$ || -z "$pkg" ]] && continue
  if dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q "install ok installed"; then
    print_skip "$pkg"
  else
    MISSING_APT+=("$pkg")
  fi
done < "$SCRIPT_DIR/packages-apt.txt"

if [[ ${#MISSING_APT[@]} -gt 0 ]]; then
  print_step "Installing: ${MISSING_APT[*]}"
  sudo apt-get install -y "${MISSING_APT[@]}"
  print_ok "Installed: ${MISSING_APT[*]}"
fi

printf "\n"

# ── 2. Homebrew ───────────────────────────────────────────────────────────────
printf "  ${BOLD}Homebrew${RESET}\n"

BREW_BIN="/home/linuxbrew/.linuxbrew/bin/brew"

if command -v brew &>/dev/null || [[ -x "$BREW_BIN" ]]; then
  print_skip "Homebrew"
else
  print_step "Installing Homebrew..."
  NONINTERACTIVE=1 /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
  print_ok "Homebrew installed"
fi

# Ensure brew is in PATH for this session
if [[ -x "$BREW_BIN" ]] && ! command -v brew &>/dev/null; then
  eval "$("$BREW_BIN" shellenv)"
fi

if ! command -v brew &>/dev/null; then
  print_error "brew not found after install. Check the Homebrew installation output above."
  exit 1
fi

printf "\n"

# ── 3. Brewfile ───────────────────────────────────────────────────────────────
printf "  ${BOLD}Brewfile${RESET}\n"

print_step "Installing shared formulas..."
brew bundle install --file="$REPO_ROOT/shared/Brewfile"
print_ok "Shared formulas installed"

printf "\n"

# ── 4. Default shell → zsh ────────────────────────────────────────────────────
printf "  ${BOLD}Shell${RESET}\n"

ZSH_PATH="$(command -v zsh)"
if [[ "$SHELL" == "$ZSH_PATH" ]]; then
  print_skip "zsh already the default shell"
else
  if ! grep -qF "$ZSH_PATH" /etc/shells; then
    echo "$ZSH_PATH" | sudo tee -a /etc/shells > /dev/null
  fi
  chsh -s "$ZSH_PATH"
  print_ok "Default shell set to $ZSH_PATH (takes effect on next login)"
fi

printf "\n"

# ── 5. Dotfiles ───────────────────────────────────────────────────────────────
printf "  ${BOLD}Dotfiles${RESET}\n"

mkdir -p "$HOME/.config" "$HOME/.config/Code/User"
backup_and_copy "$REPO_ROOT/dotfiles/.zshrc"              "$HOME/.zshrc"
backup_and_copy "$REPO_ROOT/dotfiles/starship.toml"       "$HOME/.config/starship.toml"
backup_and_copy "$REPO_ROOT/dotfiles/.gitignore_global"   "$HOME/.gitignore_global"
backup_and_copy "$REPO_ROOT/dotfiles/vscode-settings.json" "$HOME/.config/Code/User/settings.json"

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

git config --global user.name        "$GIT_NAME"
git config --global user.email       "$GIT_EMAIL"
git config --global core.editor      nano
git config --global core.excludesfile "$HOME/.gitignore_global"
git config --global init.defaultBranch main
git config --global pull.rebase      true

print_ok "Git configured for $GIT_NAME <$GIT_EMAIL>"

printf "\n"

# ── 7. VSCode & gcloud ────────────────────────────────────────────────────────
printf "  ${BOLD}VSCode & gcloud${RESET}\n"

if command -v code &>/dev/null; then
  print_skip "VSCode"
elif command -v snap &>/dev/null; then
  print_step "Installing VSCode (snap)..."
  sudo snap install code --classic
  print_ok "VSCode"
else
  print_warn "VSCode: snap not available. Install manually from https://code.visualstudio.com"
fi

if command -v gcloud &>/dev/null; then
  print_skip "gcloud"
elif command -v snap &>/dev/null; then
  print_step "Installing gcloud (snap)..."
  sudo snap install google-cloud-cli --classic
  print_ok "gcloud"
else
  print_warn "gcloud: snap not available. Install manually from https://cloud.google.com/sdk/docs/install"
fi

printf "\n"

# ── 8. VSCode extensions ─────────────────────────────────────────────────────
printf "  ${BOLD}VSCode extensions${RESET}\n"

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

# ── 9. Personal apps ─────────────────────────────────────────────────────────
if $PERSONAL; then
  printf "  ${BOLD}Personal apps${RESET}\n"

  # Shared personal brew formulas (CLI tools, if any)
  brew bundle install --file="$REPO_ROOT/shared/Brewfile.personal"
  # Ensure Flatpak + Flathub are available (Pop!_OS ships with both)
  FLATPAK_OK=false
  if command -v flatpak &>/dev/null; then
    if flatpak remotes 2>/dev/null | grep -q "flathub"; then
      FLATPAK_OK=true
    else
      print_step "Adding Flathub remote..."
      flatpak remote-add --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
      FLATPAK_OK=true
    fi
  fi

  # Discord
  if $FLATPAK_OK; then
    if flatpak list 2>/dev/null | grep -q "com.discordapp.Discord"; then
      print_skip "Discord"
    else
      print_step "Installing Discord (Flatpak)..."
      flatpak install -y flathub com.discordapp.Discord
      print_ok "Discord"
    fi
  else
    print_warn "Discord: Flatpak not available. Install manually from https://discord.com/download"
  fi

  # Steam
  if $FLATPAK_OK; then
    if flatpak list 2>/dev/null | grep -q "com.valvesoftware.Steam"; then
      print_skip "Steam"
    else
      print_step "Installing Steam (Flatpak)..."
      flatpak install -y flathub com.valvesoftware.Steam
      print_ok "Steam"
    fi
  else
    print_warn "Steam: Flatpak not available. Install manually: sudo apt install steam"
  fi

  # Cursor — no official Linux package manager entry as of 2026
  # Download the AppImage or .deb from https://cursor.com
  print_warn "Cursor: no package manager entry for Linux. Download from https://cursor.com"

  # GeForce Experience is Windows-only — no Linux or macOS version exists.

  printf "\n"
fi

# ── Done ──────────────────────────────────────────────────────────────────────
print_done
printf "  ${DIM}Next steps:${RESET}\n"
printf "  ${DIM}  1. Log out and back in for the shell change to take effect${RESET}\n"
printf "  ${DIM}  2. Open a new terminal — zsh + starship should load${RESET}\n"
printf "  ${DIM}  3. Run 'nvm install --lts' to install Node${RESET}\n"
printf "\n"
