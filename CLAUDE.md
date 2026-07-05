# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Overview

This is a personal dotfiles repository supporting both macOS and Arch Linux. Configuration files are symlinked into place by `install.sh`, which is idempotent and safe to re-run.

## Installation

```bash
./install.sh
```

After install, start tmux and press `Ctrl+l` then `I` (capital I) to install tmux plugins via TPM.

## Repository Structure

- `common/` — Shared configs for all platforms (nvim, tmux, zsh, starship, git, etc.)
- `mac/` — macOS-specific overrides (ghostty, tmux local config, raycast, etc.)
- `linux/` — Arch Linux overrides (ghostty, tmux, hyprland)

Symlink targets:
| Source | Destination |
|--------|-------------|
| `common/nvim/` | `~/.config/nvim` |
| `common/.gitconfig` | `~/.gitconfig` |
| `common/tmux/.tmux.conf` | `~/.tmux.conf` |
| `common/starship/starship.toml` | `~/.config/starship.toml` |
| `common/zsh/.zshrc` | `~/.zshrc` |
| `common/claude/skills/<skill>/` | `~/.claude/skills/<skill>` (one symlink per skill) |
| `mac/tmux/tmux.conf` | `~/.tmux.conf.local` |
| `mac/ghostty/config` | `~/.config/ghostty/config` |

## Neovim Configuration

Built on **LazyVim** (`common/nvim/`). Key layout:

- `lua/config/lazy.lua` — Plugin spec entrypoint; imports LazyVim defaults + `lua/plugins/`
- `lua/config/keymaps.lua` — Custom keymaps
- `lua/config/options.lua` — Custom options (relative numbers off, MDX filetype)
- `lua/plugins/` — Custom plugin overrides and additions

### Theme Logic

`lua/plugins/theme.lua` dynamically picks the colorscheme: on Linux with Omarchy it reads `~/.config/omarchy/current/theme/neovim.lua`; on macOS it defaults to **Kanagawa Dragon**.

### Notable Plugins

- **opencode.nvim** — AI coding assistant, keymaps under `<leader>o`
- **snacks.nvim** — Various UI improvements; scroll animation disabled via `snacks-animated-scrolling-off.lua`
- **LazyVim extras** — `lazyvim.plugins.extras.lang.astro` enabled

## Shell (Zsh, cross-platform)

`common/zsh/.zshrc` is shared across macOS and Linux. Load order matters:
1. Omarchy zsh integration (Linux only, sourced early)
2. Editor, history, pyenv config
3. Aliases and functions
4. Tool inits: zoxide, mise, starship, oh-my-posh, thefuck
5. zsh-autosuggestions (before syntax highlighting)
6. zsh-syntax-highlighting (must be last)

`cd` is aliased to `z` (zoxide). `vim`/`v` aliased to `nvim`. `g` aliased to `git`.

### fzf functions

All fzf functions live inside `if command -v fzf` and require fzf to be installed. Shell integration (Ctrl-R, Ctrl-T, Alt-C) is sourced via `fzf --zsh` with a file-based fallback for older versions.

| Function | Description |
|----------|-------------|
| `fe` | Fuzzy find files (fd), open selection in nvim |
| `fif` | Fuzzy find by file contents (rg), open at line in nvim |
| `fzp` | Fuzzy cd into a directory |
| `fco` | Fuzzy git branch checkout with log preview |
| `rgt` | Fuzzy select rg file type, then search |
| `yayf` | Fuzzy Arch package install via yay (Linux only) |

## Claude Configuration

### Global CLAUDE.md

`common/claude/CLAUDE.md` is symlinked to `~/.claude/CLAUDE.md` by install.sh. It contains Karpathy's 4 behavioral principles (think before coding, simplicity first, surgical changes, goal-driven execution) plus personal context: identity, communication preferences, tool preferences, and what to avoid.

Project-specific `CLAUDE.md` files extend this — they don't replace it.

### Skills

`common/claude/skills/` contains Claude Code skills. Each skill is a directory symlinked individually into `~/.claude/skills/` by install.sh.

Current skills:
- `voice-of-kai/` — Universal voice reference and banned phrases. Loaded as context by the writing skills, not invoked directly.
- `voice-review/` — Reviews accumulated voice feedback and proposes updates to the voice documents.
- `kai-professional-writing/` — Portfolio, bio, LinkedIn, executive communications.
- `kai-reflective-writing/` — Essays, opinion, travel writing, journal, links.
- `kai-technical-writing/` — TIL posts, tutorials, code walkthroughs.
- `kai-working-style/` — Standing collaboration context. Process, not output. Auto-triggers on any problem-solving or building session.

Writing skills inherit from `voice-of-kai/`. `kai-working-style` is independent — it governs how to work, not how to write.

To add a new skill: create a directory in `common/claude/skills/<skill-name>/` with a `SKILL.md`. Re-run install.sh to symlink it.

## Music Stack (Linux only)

`linux/mpd/mpd.conf` — MPD music daemon. Music lives at `/mnt/unas/media/Music` (NAS mount). Outputs: PipeWire (playback) + FIFO at `/tmp/mpd.fifo` (cava visualizer).

`linux/rmpc/` — rmpc TUI MPD client config and dynamic theme system.

### rmpc Dynamic Theme System

The theme system reacts to album art on every song change:

1. **`base-theme.ron`** — Static neutral base (all rmpc default blues/yellows replaced with white/grey). Intentionally omits `highlighted_item_style`, `current_item_style`, `cava`, `progress_bar`, and `scrollbar` — those are dynamic.
2. **`theme-switcher/on_song_change.sh`** — Hook triggered by rmpc on song change. Extracts album art → K-means clustering (CIELAB space, k=50) → picks accent color → concatenates dynamic fields onto base theme → hot-reloads via `rmpc remote`.

**Non-obvious gotchas:**
- Hot-reload command is `rmpc remote set theme <PATH>` — `touch config.ron` does NOT trigger a theme update
- rmpc field naming is inverted from what you'd expect: `highlighted_item_style` = **currently playing** row (vivid accent), `current_item_style` = **cursor/selected** row (dimmed accent)
- Color scoring formula: `(hsv_sat × hsv_val) × share^0.3` — cube-root dampening lets small vivid accents beat muted clusters while large dominant hues still win over tiny slivers
- Force-regenerate theme without waiting for a song change: `RMPC_THEME_FORCE=1 FILE="<path>" bash ~/.config/rmpc/theme-switcher/on_song_change.sh`
- Logs at `~/.config/rmpc/theme-switcher.log`
- The `rmpc-theme-gen` binary (`~/.local/bin/rmpc-theme-gen`) is NOT in dotfiles — install separately

**Color roles:** Playing row = full accent. Cursor row, progress bar, scrollbar thumb = accent at 55% brightness. Cava bars = gradient from 40% → 100% → 150% of accent.

## Git Config

`common/.gitconfig` sets `pull.rebase = true` and uses `gh auth git-credential` for GitHub/Gist authentication. The install script sets `user.name` and `user.email` at runtime.
