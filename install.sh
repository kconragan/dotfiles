#!/usr/bin/env bash

DOTFILES_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" >/dev/null 2>&1 && pwd)"

install_if_missing() {
  local cmd="$1" install_cmd="$2"
  if ! command -v "$cmd" &>/dev/null; then
    echo " - $cmd not found. Installing now..."
    eval "$install_cmd"
  fi
}

link_config() {
  local src="$1" dest="$2"
  mkdir -p "$(dirname "$dest")"
  ln -sfn "$src" "$dest"
}

case "$(uname -s)" in
Darwin)
  echo "Setting up platform-specific dotfiles for macOS..."

  echo " - Checking for dependencies..."
  install_if_missing git "brew install git"
  install_if_missing nvim "brew install neovim"
  install_if_missing starship "brew install starship"

  echo " - Syncing Homebrew packages..."
  brew bundle --file "$DOTFILES_DIR/mac/Brewfile" --no-lock

  echo " - Installing codex CLI..."
  if ! command -v codex &>/dev/null; then
    npm install -g @openai/codex
  fi

  echo " - Configuring git credential helper..."
  if ! git config --global --get credential.https://github.com.helper >/dev/null; then
    git config --global credential.https://github.com.helper "osxkeychain"
  fi

  echo " - Symlinking platform-specific configs..."
  link_config "$DOTFILES_DIR/mac/tmux/tmux.conf" ~/.tmux.conf.local
  link_config "$DOTFILES_DIR/mac/ghostty/config" ~/.config/ghostty/config
  ;;

Linux)
  echo "Setting up platform-specific dotfiles for Linux..."

  echo " - Checking for dependencies..."
  install_if_missing git "sudo pacman -S git --noconfirm"
  install_if_missing nvim "sudo pacman -S neovim --noconfirm"
  install_if_missing starship "sudo pacman -S starship --noconfirm"
  install_if_missing zsh "sudo pacman -S zsh --noconfirm"

  echo " - Detecting CPU and installing microcode..."
  grep -q GenuineIntel /proc/cpuinfo && sudo pacman -S --needed --noconfirm intel-ucode
  grep -q AuthenticAMD /proc/cpuinfo  && sudo pacman -S --needed --noconfirm amd-ucode

  PKG_DIR="$DOTFILES_DIR/linux/packages"
  HOST_FILE="$DOTFILES_DIR/linux/hosts/$(hostname)"
  read_pkgs() { grep -v '^\s*#' "$1" | grep -v '^\s*$'; }

  echo " - Installing common personal packages (official repos)..."
  sudo pacman -S --needed --noconfirm $(read_pkgs "$PKG_DIR/common.txt")

  echo " - Installing common personal packages (AUR)..."
  if command -v yay &>/dev/null; then
    yay -S --needed --noconfirm $(read_pkgs "$PKG_DIR/common-aur.txt")
  else
    echo "   yay not found — skipping AUR packages. Install yay manually and re-run."
  fi

  if [ -f "$HOST_FILE" ]; then
    while IFS= read -r role; do
      [ -z "$role" ] && continue
      echo " - Installing $role packages..."
      [ -f "$PKG_DIR/$role.txt" ] && sudo pacman -S --needed --noconfirm $(read_pkgs "$PKG_DIR/$role.txt")
      if [ -f "$PKG_DIR/$role-aur.txt" ] && command -v yay &>/dev/null; then
        yay -S --needed --noconfirm $(read_pkgs "$PKG_DIR/$role-aur.txt")
      fi
    done < "$HOST_FILE"
  else
    echo "   No host role file at $HOST_FILE — skipping role packages."
    echo "   Create it with one role per line: workstation, server"
  fi

  if [ "$(getent passwd "$(whoami)" | cut -d: -f7)" != "/usr/bin/zsh" ]; then
    echo " - Setting default shell to zsh..."
    chsh -s /usr/bin/zsh
  fi

  echo " - Configuring git credential helper..."
  if ! git config --global --get credential.https://github.com.helper >/dev/null; then
    git config --global credential.https://github.com.helper "/usr/bin/gh auth git-credential"
  fi

  [ -f "$DOTFILES_DIR/linux/.bashrc" ] && link_config "$DOTFILES_DIR/linux/.bashrc" ~/.bashrc

  echo " - Symlinking platform-specific configs..."
  link_config "$DOTFILES_DIR/linux/tmux/tmux.conf" ~/.tmux.conf.local
  link_config "$DOTFILES_DIR/linux/ghostty/config" ~/.config/ghostty/config
  link_config "$DOTFILES_DIR/linux/ghostty/local.conf" ~/.config/ghostty/local.conf
  link_config "$DOTFILES_DIR/linux/alacritty/alacritty.toml" ~/.config/alacritty/alacritty.toml
  link_config "$DOTFILES_DIR/linux/voxtype/config.toml" ~/.config/voxtype/config.toml
  link_config "$DOTFILES_DIR/linux/walker/config.toml" ~/.config/walker/config.toml

  echo " - Setting up Hyprland..."
  mkdir -p ~/.config/hypr
  for config_file in "$DOTFILES_DIR"/linux/hypr/*.conf; do
    [ -f "$config_file" ] && ln -sfn "$config_file" ~/.config/hypr/"$(basename "$config_file")"
  done

  echo " - Setting up Helix..."
  omarchy-install-helix 2>/dev/null || true
  link_config "$DOTFILES_DIR/linux/helix/config.toml" ~/.config/helix/config.toml
  [ ! -f ~/.config/omarchy/current/theme/helix.toml ] && omarchy-theme-set-templates 2>/dev/null || true

  echo " - Setting up mpd..."
  mkdir -p ~/.local/share/mpd/playlists ~/Music
  link_config "$DOTFILES_DIR/linux/mpd/mpd.conf" ~/.config/mpd/mpd.conf
  systemctl --user enable --now mpd 2>/dev/null || true

  echo " - Setting up rmpc..."
  mkdir -p ~/.config/rmpc/themes
  link_config "$DOTFILES_DIR/linux/rmpc/config.ron" ~/.config/rmpc/config.ron
  link_config "$DOTFILES_DIR/linux/rmpc/base-theme.ron" ~/.config/rmpc/base-theme.ron
  link_config "$DOTFILES_DIR/linux/rmpc/fallback-theme.ron" ~/.config/rmpc/fallback-theme.ron
  link_config "$DOTFILES_DIR/linux/rmpc/theme-switcher/on_song_change.sh" ~/.config/rmpc/theme-switcher/on_song_change.sh
  chmod +x "$DOTFILES_DIR/linux/rmpc/theme-switcher/on_song_change.sh"

  echo " - Setting up herdr..."
  link_config "$DOTFILES_DIR/linux/herdr/config.toml" ~/.config/herdr/config.toml

  echo " - Setting up VPN controls..."
  mkdir -p ~/bin
  link_config "$DOTFILES_DIR/linux/bin/vpn_status.sh" ~/bin/vpn_status.sh
  link_config "$DOTFILES_DIR/linux/bin/vpn_toggle.sh" ~/bin/vpn_toggle.sh
  link_config "$DOTFILES_DIR/linux/bin/vpn_switch.sh" ~/bin/vpn_switch.sh
  chmod +x "$DOTFILES_DIR/linux/bin/vpn_status.sh" \
           "$DOTFILES_DIR/linux/bin/vpn_toggle.sh" \
           "$DOTFILES_DIR/linux/bin/vpn_switch.sh"
  sudo install -m 755 "$DOTFILES_DIR/linux/bin/protonvpn-dispatcher" /etc/NetworkManager/dispatcher.d/99-protonvpn

  echo " - Disabling nm-applet (waybar handles network)..."
  link_config "$DOTFILES_DIR/linux/autostart/nm-applet.desktop" ~/.config/autostart/nm-applet.desktop

  echo " - Configuring waybar VPN module..."
  WCONF=~/.config/waybar/config.jsonc
  WCSS=~/.config/waybar/style.css
  if [ -f "$WCONF" ] && ! grep -q '"custom/vpn"' "$WCONF"; then
    python3 - "$WCONF" << 'PYEOF'
import sys, json, re
path = sys.argv[1]
clean = re.sub(r'//[^\n]*', '', open(path).read())
c = json.loads(clean)
mr = c['modules-right']
if 'custom/vpn' not in mr:
    mr.insert(mr.index('network') + 1, 'custom/vpn')
if 'interface' not in c.get('network', {}):
    c['network'] = {'interface': 'wlan0', **c['network']}
c['custom/vpn'] = {
    'exec': '~/bin/vpn_status.sh',
    'return-type': 'json',
    'interval': 5,
    'on-click': '~/bin/vpn_toggle.sh',
    'on-click-right': '~/bin/vpn_switch.sh',
    'signal': 11
}
open(path, 'w').write(json.dumps(c, indent=2) + '\n')
PYEOF
  fi
  if [ -f "$WCSS" ] && ! grep -q '#custom-vpn' "$WCSS"; then
    cat >> "$WCSS" << 'EOF'

#custom-vpn {
  min-width: 12px;
  margin: 0 7.5px;
}

#custom-vpn.off {
  color: #727169;
}

#custom-vpn.fast {
  color: #98bb6c;
}

#custom-vpn.p2p {
  color: #7fb4ca;
}
EOF
  fi

  echo ""
  echo "   ── ProtonVPN setup (manual) ───────────────────────────────────────"
  echo "   The waybar VPN module is ready but needs WireGuard profiles imported."
  echo ""
  echo "   1. Go to account.proton.me → VPN → Downloads → WireGuard configuration"
  echo "   2. Download profiles for each server you want (e.g. fast, p2p)"
  echo "   3. Import each profile:"
  echo "        nmcli connection import type wireguard file <profile.conf>"
  echo "   4. Disable autoconnect (important: prevents VPN auto-connecting on boot"
  echo "      and racing with the suspend hook on resume):"
  echo "        nmcli connection modify <profile-name> connection.autoconnect no"
  echo "   5. Rename to match the expected names if needed:"
  echo "        nmcli connection modify <profile-name> connection.id proton-fast"
  echo "        nmcli connection modify <profile-name> connection.id proton-p2p"
  echo ""
  echo "   Left-click the shield icon in waybar to toggle VPN on/off."
  echo "   Right-click to switch between proton-fast and proton-p2p."
  echo "   ────────────────────────────────────────────────────────────────────"
  echo ""
  ;;

*)
  echo "Unsupported OS. Exiting."
  exit 1
  ;;
esac

echo "Installing common dotfiles..."

echo " - Setting up Neovim..."
link_config "$DOTFILES_DIR/common/nvim" ~/.config/nvim

# Purge architecture-specific binaries to prevent cross-platform crashes
# This forces nvim-treesitter to recompile parsers for the current OS
if [ -d ~/.local/share/nvim/site/parser ]; then
  echo " - Cleaning up incompatible Neovim binaries..."
  rm -rf ~/.local/share/nvim/site/parser/*.so
fi
if [ -d ~/.local/share/nvim/lazy/nvim-treesitter/parser ]; then
  rm -rf ~/.local/share/nvim/lazy/nvim-treesitter/parser/*.so
fi

echo " - Setting up git..."
link_config "$DOTFILES_DIR/common/.gitconfig" ~/.gitconfig
git config --global user.name "Kai"
git config --global user.email "kai.conragan@gmail.com"

echo " - Setting up tmux..."
link_config "$DOTFILES_DIR/common/tmux/.tmux.conf" ~/.tmux.conf

echo " - Setting up Starship..."
link_config "$DOTFILES_DIR/common/starship/starship.toml" ~/.config/starship.toml

echo " - Setting up Zsh..."
link_config "$DOTFILES_DIR/common/zsh/.zshrc" ~/.zshrc

echo " - Setting up Glow..."
link_config "$DOTFILES_DIR/common/glow/glow.yml" ~/.config/glow/glow.yml

echo " - Setting up Tmuxinator..."
mkdir -p ~/.config/tmuxinator
for config_file in "$DOTFILES_DIR"/common/tmuxinator/*.yml; do
  [ -f "$config_file" ] && ln -sfn "$config_file" ~/.config/tmuxinator/"$(basename "$config_file")"
done

echo " - Setting up Claude global config..."
link_config "$DOTFILES_DIR/common/claude/CLAUDE.md" ~/.claude/CLAUDE.md

echo " - Setting up Claude skills..."
mkdir -p ~/.claude/skills
for skill_dir in "$DOTFILES_DIR/common/claude/skills"/*/; do
  if [ -d "$skill_dir" ]; then
    skill_name=$(basename "$skill_dir")
    ln -sfn "${skill_dir%/}" ~/.claude/skills/"$skill_name"
  fi
done

if ! command -v rmpc-theme-gen &>/dev/null; then
  echo " - Installing rmpc-theme-gen from source..."
  if ! command -v cargo &>/dev/null; then
    curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y --no-modify-path 2>/dev/null || true
    . "$HOME/.cargo/env" 2>/dev/null || true
  fi
  if command -v cargo &>/dev/null; then
    _tmp=$(mktemp -d)
    git clone --depth 1 https://github.com/animegolem/RMPC-Auto-Theme.git "$_tmp" 2>/dev/null \
      && (cd "$_tmp/theme-switcher" && bash build.sh install 2>/dev/null) \
      || true
    rm -rf "$_tmp"
  fi
  command -v rmpc-theme-gen &>/dev/null \
    && echo "   - rmpc-theme-gen installed" \
    || echo "   - rmpc-theme-gen build failed (dynamic themes unavailable)"
fi

if [ ! -d ~/.tmux/plugins/tpm ]; then
  echo " - Installing Tmux Plugin Manager..."
  git clone https://github.com/tmux-plugins/tpm ~/.tmux/plugins/tpm
fi
