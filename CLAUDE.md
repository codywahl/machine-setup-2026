# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What this repo is

Reproducible developer environment as code — shell scripts to configure a fresh macOS or Linux machine. No build system, no tests, no CI. The "artifacts" are dotfiles and setup scripts.

## Running the setup scripts

```bash
# macOS
bash mac/setup.sh
bash mac/setup.sh --personal   # also installs Discord, Steam

# Linux (Pop!_OS / apt-based)
bash linux/setup.sh
bash linux/setup.sh --personal
```

Scripts are idempotent — safe to re-run. Each step checks before acting.

## Capturing current Mac state

```bash
bash capture-mac-state.sh
# Writes mac-state.txt with Brewfile, dotfiles, VSCode extensions, git config (secrets redacted)
```

## Architecture

**Brewfile split:**
- `shared/Brewfile` — brew formulas used by both Mac and Linux
- `shared/Brewfile.personal` — personal brew formulas (behind `--personal`)
- `mac/Brewfile` — Mac-only casks (GUI apps)
- `mac/Brewfile.personal` — personal Mac casks

**Dotfiles** are copied (not symlinked) to `~` by setup scripts. `dotfiles/` is the source of truth. VSCode settings live in `dotfiles/vscode-settings.json` and are copied to `~/Library/Application Support/Code/User/settings.json` on Mac.

**VSCode extensions** are listed in `shared/vscode-extensions.txt` and installed via `code --install-extension` during setup.

**`--personal` flag** controls whether personal apps (Discord, Steam) are installed. Default mode is safe for work machines.

**git config** is prompted at runtime if not already set — never hardcoded. Global git settings applied: `core.editor=nano`, `pull.rebase=true`, `init.defaultBranch=main`.
