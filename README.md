# My Dotfiles

A dark Japanese anime desktop for Arch Linux and Hyprland: black, gray and white with a red accent.

![Desktop](./screenshots/desktop.jpg)

| Application launcher | Power menu | Login screen (SDDM) |
| --- | --- | --- |
| ![Launcher](./screenshots/launcher.jpg) | ![Power menu](./screenshots/power.jpg) | ![Login screen](./screenshots/login.jpg) |

| Terminal | Neovim in tmux | Claude panel |
| --- | --- | --- |
| ![Terminal](./screenshots/terminal.jpg) | ![Neovim](./screenshots/neovim.jpg) | ![Claude panel](./screenshots/claude.jpg) |

| This PC | Calendar |
| --- | --- |
| ![This PC](./screenshots/system.jpg) | ![Calendar](./screenshots/calendar.jpg) |

| Network | Cleanup |
| --- | --- |
| ![Network](./screenshots/network.jpg) | ![Cleanup](./screenshots/cleanup.jpg) |

## Install on a fresh Arch Linux

Start from a working Arch install (for example from `archinstall`) with a normal user that can use `sudo`, network access, and your graphics drivers.

```bash
sudo pacman -S --needed git
git clone https://github.com/dhiee1598/dotfiles.git ~/.dotfiles
~/.dotfiles/install.sh
reboot
```

Choose **Hyprland** on the login screen. Keep the repository in `~/.dotfiles`: the configs are links into it.

`install.sh` asks before installing and can be run again. It:

1. updates the system and installs `yay`;
2. installs everything in [`packages/pacman.txt`](packages/pacman.txt) and [`packages/aur.txt`](packages/aur.txt);
3. downloads the wallpaper and applies the ribbed-glass filter;
4. sets up Oh My Zsh, Powerlevel10k, the zsh plugins, the tmux plugins and AstroNvim;
5. links the configs with `stow` (files already in the way are moved to `~/.dotfiles-backup-<time>`) and adds the Claude Code status line to `~/.claude/settings.json` if you have none;
6. installs the login screen theme, enables the services and makes zsh your shell.

A laptop screen runs at its native resolution with an automatic scale, and the power menu sizes itself to it. An external screen on `HDMI-A-1` is set to 1920x1080 in `hypr/.config/hypr/hyprland.lua`.

For the Claude panel, also [install Claude Code](https://code.claude.com/docs/en/setup) and sign in. The `+` next to the Terminal tab asks for a folder and, once you approve it, opens another Claude session in the same panel (up to four).

### Claude Code skills and plugins (optional)

After installing Claude Code and signing in, run:

```bash
~/.dotfiles/claude-setup.sh
```

It downloads the skills listed in `claude/skills.txt` from their GitHub repositories at fixed commits, installs the superpowers, ponytail and i-have-adhd plugins (latest versions) and copies `claude/CLAUDE.md` to `~/.claude/`. Skills and a `CLAUDE.md` you already have are kept. Hooks, sign-in, history and memory are not copied.

## Keys

| Keys | Action |
| --- | --- |
| `Super` + `Enter` | Terminal |
| `Super` + `Space` | Application launcher |
| `Super` + `C` | Open or hide the Claude panel |
| `Super` + `Shift` + `C` | Close the Claude panel |
| `Super` + `S` | Open, hide or show Spotify |
| `Super` + `Q` | Close the window |
| `Super` + `F` / `T` | Fullscreen / float |
| `Super` + left or right drag | Move or resize a window |
| `Super` + `1`..`0` | Switch workspace (add `Shift` to move the window) |
| `Super` + `F4` | Power menu |
| `Print` / `Shift` + `Print` | Screenshot of the screen / a region |
| `Ctrl` + `S` | tmux prefix |

## Waybar buttons

| Button | Click |
| --- | --- |
| Song and bars | Media controls |
| Clock | Calendar |
| Robot | Claude panel (right-click closes it) |
| Speaker | Sound settings |
| Network | Connection details, Wi-Fi list and the full editor |
| Wrench | "This PC" details; hover it for the two buttons below |
| Update | Upgrades official and AUR packages (`yay -Syu`) in a terminal |
| Broom | Cleanup, see below |
| Power | Power menu |

### Cleanup

The broom opens a terminal, shows how much space is used, and asks before deleting:

- the pacman package cache, everything in `~/.cache` (including yay builds) and system logs older than two weeks;
- packages nothing depends on any more (pacman asks again);
- the trash (asked separately, cannot be undone).

Close your browser and Spotify first. Without the package cache you cannot downgrade a package offline.

## What is in here

| Folder | Contents |
| --- | --- |
| `hypr` | Hyprland (Lua), hyprlock, hyprpaper, hypridle |
| `waybar`, `rofi`, `wlogout`, `swaync` | Bar, launcher, power menu, notifications |
| `panels` | Calendar, media, network, "This PC", sound theme, update and cleanup |
| `claude-panel` | Claude panel, adapted from [Anserin](https://github.com/lukpednoi/Anserin) (AGPL-3.0, see its folder) |
| `kitty`, `tmux`, `nvim`, `zsh`, `neofetch` | Terminal and editor |
| `sddm`, `gtk-3.0`, `gtk-4.0`, `xdg-desktop-portal`, `cava`, `backgrounds` | Login screen, toolkit themes, visualizer, wallpapers |
| `packages` | Package lists used by `install.sh` |

`zsh/.zshrc` and `zsh/.p10k.zsh` are copied to your home folder instead of linked, so private additions stay out of git.

To refresh the package lists after installing something new, add its name to `packages/pacman.txt` or `packages/aur.txt`.

## After changing things

Run the install script again, or only relink one folder:

```bash
cd ~/.dotfiles && stow -R waybar
```

The login screen theme is a copy, so run `install.sh` again (or copy `sddm/.config/sddm/themes/dotfiles-modern` and the wallpaper to `/usr/share/sddm/themes/`) after changing it. Preview it with:

```bash
sddm-greeter --test-mode --theme /usr/share/sddm/themes/dotfiles-modern
```

## Wallpaper

`manga-dark.png` from [0xbbuddha/Nought](https://github.com/0xbbuddha/Nought) (MIT), upscaled to 3840x2160 with a ribbed-glass filter. The art is not stored in this repository; `install.sh` downloads it. If that fails, save any image as `~/.config/backgrounds/anime/wall.jpg` and a round 400px picture as `avatar.png` next to it.

Optional: put a GIF of about 120px at `~/.config/panels/mascot.gif` for the media popup.

## Troubleshooting

**The music bars do not move.** Point CAVA at your speaker's monitor. Find it with `pactl list short sources`, then add to `~/.config/cava/waybar`:

```ini
[input]
method = pulse
source = alsa_output.YOUR_OUTPUT.monitor
```

**tmux looks unstyled or plugins are missing.** Press `Ctrl` + `S`, then `I`.

**The Claude panel crashes after a Qt update.** Rebuild or update `quickshell`.
