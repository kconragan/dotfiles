#!/usr/bin/env bash

# 1. Variable and OS detection
DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"
case "$(uname -s)" in
Darwin)
  # This is macOS
  echo "Setting up platform-specific dotfiles for macOS..."

  # Check for and install essential dependencies
  echo " - Checking for dependencies..."
  if ! command -v git &>/dev/null; then
    echo " - Git not found. Installing now..."
    brew install git
  fi
  if ! command -v nvim &>/dev/null; then
    echo " - Neovim not found. Installing now..."
    brew install neovim
  fi
  if ! command -v reattach-to-user-namespace &>/dev/null; then
    echo " - reattach-to-user-namespace not found. Installing now..."
    brew install reattach-to-user-namespace
  fi
  if ! command -v eza &>/dev/null; then
    echo " - Eza not found. Installing now..."
    brew install eza
  fi
  if ! command -v zoxide &>/dev/null; then
    echo " - Zoxide not found. Installing now..."
    brew install zoxide
  fi
  if ! command -v fastfetch &>/dev/null; then
    echo " - Fastfetch not found. Installing now..."
    brew install fastfetch
  fi
  if ! command -v zsh-syntax-highlighting &>/dev/null; then
    echo " - ZSH Syntax Highlighting not found. Installing now..."
    brew install zsh-syntax-highlighting
  fi
  if ! command -v starship &>/dev/null; then
    echo " - Starship not found. Installing now..."
    brew install starship
  fi

  # Add macOS specific git configuration here
  echo " - Configuring git credentials and user info..."
  git config --global user.name "Kai"
  git config --global user.email "kai.conragan@gmail.com"

  # Conditionally set the credential helper for GitHub only if not already set
  if ! git config --global --get credential.https://github.com.helper >/dev/null; then
    git config --global credential.https://github.com.helper "osxkeychain"
  fi

  # Symlink platform-specific tmux override
  echo " - Symlinking platform-specific tmux override config"
  ln -sfn "$DOTFILES_DIR/mac/tmux/tmux.conf" ~/.tmux.conf.local

  # Symlink platform-specific Ghostty config
  echo " - Symlinking platform-specific Ghostty config"
  mkdir -p ~/.config/ghostty
  ln -sfn "$DOTFILES_DIR/mac/ghostty/config" ~/.config/ghostty/config
  ;;

Linux)
  # This is Linux
  echo "Setting up platform-specific dotfiles for Linux..."

  # Check for and install essential dependencies
  echo " - Checking for dependencies..."
  if ! command -v git &>/dev/null; then
    echo " - Git not found. Installing now..."
    sudo pacman -S git --noconfirm
  fi
  if ! command -v nvim &>/dev/null; then
    echo " - Neovim not found. Installing now..."
    sudo pacman -S neovim --noconfirm
  fi
  if ! command -v starship &>/dev/null; then
    echo " - Starship not found. Installing now..."
    sudo pacman -S starship --noconfirm
  fi
  if ! command -v zsh &>/dev/null; then
    echo " - Zsh not found. Installing now..."
    sudo pacman -S zsh --noconfirm
  fi

  # Set default shell to zsh
  if [ "$(getent passwd "$(whoami)" | cut -d: -f7)" != "/usr/bin/zsh" ]; then
    echo " - Setting default shell to zsh..."
    chsh -s /usr/bin/zsh
  fi

  # Add Linux specific git configuration here
  echo " - Configuring git credentials and user info..."
  git config --global user.name "Kai"
  git config --global user.email "kai.conragan@gmail.com"

  # Conditionally set the credential helper for GitHub only if not already set
  if ! git config --global --get credential.https://github.com.helper >/dev/null; then
    git config --global credential.https://github.com.helper "/usr/bin/gh auth git-credential"
  fi

  if [ -f "$DOTFILES_DIR/linux/.bashrc" ]; then
    echo " - Symlinking platform-specific .bashrc"
    ln -sfn "$DOTFILES_DIR/linux/.bashrc" ~/.bashrc
  fi

  # Symlink platform-specific tmux override
  echo " - Symlinking platform-specific tmux override config"
  ln -sfn "$DOTFILES_DIR/linux/tmux/tmux.conf" ~/.tmux.conf.local

  # Symlink platform-specific Ghostty config
  echo " - Symlinking platform-specific Ghostty config"
  mkdir -p ~/.config/ghostty
  ln -sfn "$DOTFILES_DIR/linux/ghostty/config" ~/.config/ghostty/config

  # Symlink voxtype config
  echo " - Symlinking voxtype config"
  mkdir -p ~/.config/voxtype
  ln -sfn "$DOTFILES_DIR/linux/voxtype/config.toml" ~/.config/voxtype/config.toml

  # Symlink walker config
  echo " - Symlinking walker config"
  mkdir -p ~/.config/walker
  ln -sfn "$DOTFILES_DIR/linux/walker/config.toml" ~/.config/walker/config.toml

  # Symlink Hyprland configuration
  echo " - Setting up Hyprland..."
  mkdir -p ~/.config/hypr

  # Find all .conf files in the source directory and create a symlink for each
  for config_file in "$DOTFILES_DIR"/linux/hypr/*.conf; do
    if [ -f "$config_file" ]; then
      target_name=$(basename "$config_file")
      echo "   - Symlinking $target_name"
      ln -sfn "$config_file" ~/.config/hypr/"$target_name"
    fi
  done

  # Helix editor
  echo " - Checking for helix..."
  if ! command -v helix &>/dev/null; then
    sudo pacman -S helix --noconfirm
  fi
  echo " - Setting up Helix..."
  omarchy-install-helix 2>/dev/null || true
  mkdir -p ~/.config/helix
  ln -sfn "$DOTFILES_DIR/linux/helix/config.toml" ~/.config/helix/config.toml
  if [ ! -f ~/.config/omarchy/current/theme/helix.toml ]; then
    omarchy-theme-set-templates 2>/dev/null || true
  fi

  # MPD music daemon
  echo " - Checking for mpd..."
  if ! command -v mpd &>/dev/null; then
    sudo pacman -S mpd --noconfirm
  fi
  echo " - Setting up mpd..."
  mkdir -p ~/.config/mpd ~/.local/share/mpd/playlists ~/Music
  ln -sfn "$DOTFILES_DIR/linux/mpd/mpd.conf" ~/.config/mpd/mpd.conf
  systemctl --user enable --now mpd 2>/dev/null || true

  # rmpc music player (AUR)
  echo " - Checking for rmpc..."
  if ! command -v rmpc &>/dev/null; then
    yay -S rmpc --noconfirm
  fi
  echo " - Setting up rmpc..."
  mkdir -p ~/.config/rmpc ~/.config/rmpc/themes ~/.config/rmpc/theme-switcher
  ln -sfn "$DOTFILES_DIR/linux/rmpc/config.ron" ~/.config/rmpc/config.ron
  ln -sfn "$DOTFILES_DIR/linux/rmpc/base-theme.ron" ~/.config/rmpc/base-theme.ron
  ln -sfn "$DOTFILES_DIR/linux/rmpc/theme-switcher/on_song_change.sh" ~/.config/rmpc/theme-switcher/on_song_change.sh
  chmod +x "$DOTFILES_DIR/linux/rmpc/theme-switcher/on_song_change.sh"

  # herdr terminal workspace manager
  echo " - Checking for herdr..."
  if ! command -v herdr &>/dev/null; then
    curl -fsSL https://herdr.dev/install.sh | sh
  fi
  echo " - Setting up herdr..."
  mkdir -p ~/.config/herdr
  ln -sfn "$DOTFILES_DIR/linux/herdr/config.toml" ~/.config/herdr/config.toml
  ;;

*)
  echo "Unsupported OS. Exiting."
  exit 1
  ;;
esac

# 2. Install common and platform-specific dotfiles
echo "Installing common dotfiles..."

# Symlink Neovim configuration
echo " - Setting up Neovim..."
mkdir -p ~/.config
ln -sfn "$DOTFILES_DIR/common/nvim" ~/.config/nvim

# Purge architecture-specific binaries to prevent cross-platform crashes
# This forces nvim-treesitter to recompile parsers for the current OS
if [ -d ~/.local/share/nvim/site/parser ]; then
  echo " - Cleaning up incompatible Neovim binaries..."
  rm -rf ~/.local/share/nvim/site/parser/*.so
fi
if [ -d ~/.local/share/nvim/lazy/nvim-treesitter/parser ]; then
  rm -rf ~/.local/share/nvim/lazy/nvim-treesitter/parser/*.so
fi

# Symlink gitconfig
echo " - Setting up git..."
ln -sfn "$DOTFILES_DIR/common/.gitconfig" ~/.gitconfig

# Symlink main tmux config
echo " - Setting up tmux..."
ln -sfn "$DOTFILES_DIR/common/tmux/.tmux.conf" ~/.tmux.conf

# Symlink Starship configuration
echo " - Setting up Starship..."
mkdir -p ~/.config
ln -sfn "$DOTFILES_DIR/common/starship/starship.toml" ~/.config/starship.toml

# Symlink Zsh configuration
echo " - Setting up Zsh..."
ln -sfn "$DOTFILES_DIR/common/zsh/.zshrc" ~/.zshrc

# Symlink Glow configuration
echo " - Setting up Glow..."
mkdir -p ~/.config/glow
ln -sfn "$DOTFILES_DIR/common/glow/glow.yml" ~/.config/glow/glow.yml

# Symlink Tmuxinator configuration
echo " - Setting up Tmuxinator..."
mkdir -p ~/.config/tmuxinator
for config_file in "$DOTFILES_DIR"/common/tmuxinator/*.yml; do
  if [ -f "$config_file" ]; then
    target_name=$(basename "$config_file")
    ln -sfn "$config_file" ~/.config/tmuxinator/"$target_name"
  fi
done

# Symlink global Claude Code configuration
echo " - Setting up Claude global config..."
mkdir -p ~/.claude
ln -sfn "$DOTFILES_DIR/common/claude/CLAUDE.md" ~/.claude/CLAUDE.md

# Symlink Claude Code skills
echo " - Setting up Claude skills..."
mkdir -p ~/.claude/skills
for skill_dir in "$DOTFILES_DIR/common/claude/skills"/*/; do
  if [ -d "$skill_dir" ]; then
    skill_name=$(basename "$skill_dir")
    ln -sfn "${skill_dir%/}" ~/.claude/skills/"$skill_name"
  fi
done

# Install Tmux Plugin Manager if it doesn't exist
if [ ! -d ~/.tmux/plugins/tpm ]; then
  echo " - Installing Tmux Plugin Manager..."
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi
