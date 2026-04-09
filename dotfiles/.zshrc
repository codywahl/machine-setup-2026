# ── Homebrew (must come first — sets PATH for brew --prefix) ────────────────
if [[ -f "/opt/homebrew/bin/brew" ]]; then
  eval "$(/opt/homebrew/bin/brew shellenv)"           # macOS Apple Silicon
elif [[ -f "/usr/local/bin/brew" ]]; then
  eval "$(/usr/local/bin/brew shellenv)"              # macOS Intel
elif [[ -f "/home/linuxbrew/.linuxbrew/bin/brew" ]]; then
  eval "$(/home/linuxbrew/.linuxbrew/bin/brew shellenv)"  # Linux
fi

# ── PATH ─────────────────────────────────────────────────────────────────────
export PATH="$HOME/.local/bin:$PATH"

# ── NVM ──────────────────────────────────────────────────────────────────────
# nvm is installed via Homebrew on both platforms; $HOME/.nvm is a fallback
# for standalone installs (e.g. machines not set up with this repo).
export NVM_DIR="$HOME/.nvm"
if [ -s "$(brew --prefix)/opt/nvm/nvm.sh" ]; then
  \. "$(brew --prefix)/opt/nvm/nvm.sh"
  [ -s "$(brew --prefix)/opt/nvm/bash_completion" ] && \. "$(brew --prefix)/opt/nvm/bash_completion"
elif [ -s "$NVM_DIR/nvm.sh" ]; then
  \. "$NVM_DIR/nvm.sh"
  [ -s "$NVM_DIR/bash_completion" ]                 && \. "$NVM_DIR/bash_completion"
fi

# ── Tab completion (before anything that needs it) ───────────────────────────
fpath+="$(brew --prefix)/share/zsh-completions"
autoload -Uz compinit && compinit -u
autoload -Uz bashcompinit && bashcompinit

# ── zsh plugins ──────────────────────────────────────────────────────────────
source "$(brew --prefix)/share/zsh-autosuggestions/zsh-autosuggestions.zsh"
source "$(brew --prefix)/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh"

# ── Random prompt symbol per session ─────────────────────────────────────────
_prompt_symbols=('🐙' '🍣' '🍛' '🌵' '🌊' '🏔️' '🌾' '🌋' '🥝' '🌴')
export STARSHIP_SYMBOL=$_prompt_symbols[($RANDOM % $#_prompt_symbols + 1)]

# ── Starship prompt (must be last) ───────────────────────────────────────────
eval "$(starship init zsh)"
