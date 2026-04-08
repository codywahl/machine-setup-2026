# machine-setup-2026

Reproducible, opinionated developer environment as code. Scripts to configure a fresh machine exactly the way I like it.

## Quick start

**Linux (Pop!_OS / apt-based)**
```bash
git clone https://github.com/codywahl/machine-setup-2026.git
cd ~/machine-setup-2026
bash linux/setup.sh
# or: bash linux/setup.sh --personal
```

**macOS**
```bash
git clone https://github.com/codywahl/machine-setup-2026.git
cd ~/machine-setup-2026
bash mac/setup.sh
# or: bash mac/setup.sh --personal
```

## Flags

| Flag | Effect |
|---|---|
| *(none)* | Installs dev tooling only — safe for work machines |
| `--personal` | Also installs personal apps (Discord, Steam) |

## What gets installed

### Dev tools (always, both platforms)
- **Shell:** zsh + zsh-autosuggestions + zsh-syntax-highlighting + zsh-completions
- **Prompt:** Starship
- **Git:** git, gh (GitHub CLI)
- **Node:** nvm
- **Cloud:** gcloud CLI (`gcloud-cli` cask on Mac via Homebrew, `google-cloud-cli` snap on Linux)
- **Editors:** VSCode, Cursor (Mac only — no Linux package available yet)
- **Fonts:** Fira Code, Geist Mono, HackGen, JetBrains Mono, Monaspace (all Nerd Font variants)

### VSCode extensions (`shared/vscode-extensions.txt`)
- GitLens, Prettier, Jest Runner, GitHub Actions, Mermaid Chart, SQLTools
- Themes: Kanagawa, Tokyo Night, Ayu

### Personal apps (`--personal`)
| App | Linux | Mac |
|---|---|---|
| Discord | Flatpak | Brewfile.personal |
| Steam | Flatpak | Brewfile.personal |
| Cursor | see note | Brewfile |

> **Cursor on Linux:** No official package manager entry exists. Download from https://cursor.com

## Design decisions

- **Copy-based dotfiles:** Config files are copied to `~`, not symlinked. Simple and transparent.
- **Idempotent:** Each step checks if something is already installed before acting. Safe to re-run.
- **No secrets:** No SSH keys, credentials, or tokens are handled here.
- **Homebrew on both platforms:** Brew formulas live in `shared/Brewfile` and are used by both platforms. Mac additionally runs `mac/Brewfile` for casks (GUI apps), since casks are macOS-only.
- **git config:** Prompted at runtime if not already set. Never hardcoded in this repo.

## Repo structure

```
├── dotfiles/
│   ├── .zshrc                  Cross-platform (Mac + Linux)
│   ├── starship.toml
│   ├── .gitconfig.template     Reference only — setup scripts use git config commands
│   └── .gitignore_global
├── mac/
│   ├── setup.sh
│   ├── Brewfile                Mac-only casks
│   └── Brewfile.personal       Personal Mac casks (--personal flag)
├── linux/
│   ├── setup.sh
│   └── packages-apt.txt        System-level packages (apt only)
├── shared/
│   ├── Brewfile                Brew formulas for both platforms
│   ├── Brewfile.personal       Personal brew formulas (--personal flag)
│   └── vscode-extensions.txt
└── capture-mac-state.sh        Snapshot current Mac environment → mac-state.txt
```

## Capturing your current Mac state

```bash
bash capture-mac-state.sh
```

Writes a snapshot of your current Brewfile, dotfiles, VSCode extensions, and git config to `mac-state.txt`. Secrets (tokens, keys, passwords) are automatically redacted.
