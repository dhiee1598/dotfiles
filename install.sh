#!/bin/bash
# Set up this desktop on a fresh Arch Linux install: packages, AUR packages, configs and login screen.
# Safe to run again. Configs already in the way are moved to ~/.dotfiles-backup-<time>, not deleted.
set -euo pipefail

repo=$(dirname "$(readlink -f "$0")")
backup="$HOME/.dotfiles-backup-$(date +%Y%m%d-%H%M%S)"
configs=(backgrounds cava claude-panel gtk-3.0 gtk-4.0 hypr kitty neofetch nvim panels rofi sddm swaync tmux waybar wlogout xdg-desktop-portal)

step() { printf '\n\033[1;31m==>\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33mwarning:\033[0m %s\n' "$*" >&2; }
list() { grep -vE '^[[:space:]]*(#|$)' "$repo/packages/$1.txt"; }
fetch() { [[ -d $2 ]] || git clone --depth 1 "$1" "$2"; }

keep_old() { # move $1 (inside HOME) to the backup folder
    local rel=${1#"$HOME/"}
    mkdir -p "$backup/$(dirname "$rel")"
    mv "$1" "$backup/$rel"
    echo "  moved ~/$rel to $backup"
}

[[ $EUID -ne 0 ]] || { echo "Run as your normal user, not root. The script uses sudo when needed." >&2; exit 1; }
command -v pacman >/dev/null || { echo "This script is for Arch Linux." >&2; exit 1; }

step "Updating the system"
sudo pacman -Syu --needed git base-devel

if ! command -v yay >/dev/null; then
    step "Installing yay"
    build=$(mktemp -d)
    git clone --depth 1 https://aur.archlinux.org/yay.git "$build/yay"
    (cd "$build/yay" && makepkg -si)
fi

step "Installing packages"
mapfile -t native < <(list pacman)
sudo pacman -S --needed "${native[@]}"

step "Installing AUR packages"
mapfile -t aur < <(list aur)
yay -S --needed "${aur[@]}" || warn "some AUR packages failed, run: yay -S --needed ${aur[*]}"

step "Wallpaper"
art="$repo/backgrounds/.config/backgrounds/anime"
if [[ -f $art/wall.jpg ]]; then
    echo "  already there"
else
    mkdir -p "$art"
    # ribbed-glass filter: vertical ridges 28px wide that bend and shade the picture
    R='floor(X/28)' p='(mod(X,28)/28-0.5)'
    sx="X+$p*17" sy="Y+9*sin($R*1.7)+4*sin($R*0.31)" sh="(1.12-0.55*pow(abs($p)*2,4)-0.08*abs($p))"
    { curl -fL -o "$art/manga-dark.png" https://raw.githubusercontent.com/0xbbuddha/Nought/HEAD/hypr/wallpapers/manga-dark.png &&
        ffmpeg -loglevel error -y -i "$art/manga-dark.png" -vf "scale=3840:2160:flags=lanczos,format=gbrp,geq=r='clip(r($sx,$sy)*$sh,0,255)':g='clip(g($sx,$sy)*$sh,0,255)':b='clip(b($sx,$sy)*$sh,0,255)'" -frames:v 1 -q:v 2 "$art/wall.jpg" &&
        ffmpeg -loglevel error -y -i "$art/manga-dark.png" -vf "scale=3840:2160:flags=lanczos,crop=700:700:690:720,scale=400:400,format=rgba,geq=r='r(X,Y)':g='g(X,Y)':b='b(X,Y)':a='255*lte(hypot(X-200,Y-200),199)'" -frames:v 1 "$art/avatar.png"
    } || warn "wallpaper download failed, see the Wallpaper section in README.md"
fi

step "Shell and tmux extras"
fetch https://github.com/ohmyzsh/ohmyzsh "$HOME/.oh-my-zsh"
custom="$HOME/.oh-my-zsh/custom"
fetch https://github.com/romkatv/powerlevel10k "$custom/themes/powerlevel10k"
fetch https://github.com/zsh-users/zsh-autosuggestions "$custom/plugins/zsh-autosuggestions"
fetch https://github.com/zsh-users/zsh-syntax-highlighting "$custom/plugins/zsh-syntax-highlighting"
fetch https://github.com/MichaelAquilina/zsh-you-should-use "$custom/plugins/you-should-use"
fetch https://github.com/tmux-plugins/tpm "$HOME/.tmux/plugins/tpm"
# copied, not linked, so anything private you add later never ends up in git
for file in .zshrc .p10k.zsh; do
    cmp -s "$repo/zsh/$file" "$HOME/$file" && continue
    [[ -e $HOME/$file || -L $HOME/$file ]] && keep_old "$HOME/$file"
    cp "$repo/zsh/$file" "$HOME/$file"
done

step "Neovim (AstroNvim)"
if [[ ! -f $HOME/.config/nvim/init.lua ]]; then
    [[ -e $HOME/.config/nvim ]] && keep_old "$HOME/.config/nvim"
    git clone --depth 1 https://github.com/AstroNvim/template "$HOME/.config/nvim"
    rm -rf "$HOME/.config/nvim/.git"
fi

step "Linking configs"
mkdir -p "$HOME/.config"   # must exist, or stow would link the whole folder to one package
for package in "${configs[@]}"; do
    while IFS= read -r -d '' source; do
        target="$HOME/${source#"$repo/$package/"}"
        [[ -e $target || -L $target ]] || continue
        if [[ $(readlink -f "$target") != "$(readlink -f "$source")" ]]; then
            keep_old "$target"
        elif [[ -L $target && $(readlink "$target") == /* ]]; then
            rm "$target"   # an absolute link into this repo: stow replaces it with its own
        fi
    done < <(find "$repo/$package" -type f ! -path '*/__pycache__/*' ! -name .gitignore -print0)
    stow -d "$repo" -t "$HOME" --restow "$package"
done
"$HOME/.tmux/plugins/tpm/bin/install_plugins" || warn "tmux plugins not installed, press Ctrl+S then I inside tmux"

step "Claude Code status line"
# lets Claude sessions outside the panel feed the usage number on the bar; a status line you already have is kept
python3 - "$HOME/.claude/settings.json" <<'PY' || warn "could not set the status line in ~/.claude/settings.json"
import json, os, sys
path = sys.argv[1]
settings = {}
if os.path.exists(path):
    with open(path) as f:
        settings = json.load(f)        # a broken file stops here and stays untouched
if "statusLine" in settings:
    print("  already set, left as it is")
else:
    settings["statusLine"] = {"type": "command", "command": "python3 ~/.config/panels/status.py statusline"}
    os.makedirs(os.path.dirname(path), mode=0o700, exist_ok=True)
    with open(path + ".tmp", "w") as f:
        json.dump(settings, f, indent=2)
    if os.path.exists(path):
        os.chmod(path + ".tmp", os.stat(path).st_mode)
    os.replace(path + ".tmp", os.path.realpath(path))
    print("  added")
PY

step "Login screen (SDDM)"
sudo mkdir -p /etc/sddm.conf.d /usr/share/sddm/themes
sudo cp "$repo/sddm/.config/sddm/sddm.conf" /etc/sddm.conf.d/10-dotfiles.conf
sudo cp -r "$repo/sddm/.config/sddm/themes/dotfiles-modern" /usr/share/sddm/themes/
if [[ -f $art/wall.jpg ]]; then
    sudo cp "$art/wall.jpg" "$art/avatar.png" /usr/share/sddm/themes/dotfiles-modern/
fi

step "Services"
sudo systemctl enable --force sddm.service
for service in NetworkManager bluetooth tailscaled; do
    sudo systemctl enable "$service.service" || warn "could not enable $service"
done

[[ ${SHELL:-} == */zsh ]] || chsh -s /usr/bin/zsh || warn "could not change your shell, run: chsh -s /usr/bin/zsh"

step "Done. Reboot, then choose Hyprland on the login screen."
echo "For the Claude panel, install Claude Code and sign in: https://code.claude.com/docs/en/setup"
