# Anime theme

## Intent
Turn the Japanese night theme into a Japanese anime theme.

## Goals
- 4K anime wallpaper from wallhaven.cc on desktop, rofi, lock and SDDM.
- Keep the ink, vermilion and gold palette, adjusted to the picked art.
- Japanese labels with English underneath on wlogout and SDDM buttons.
- Lock and login avatar cropped from the wallpaper art.
- Media popup shows `~/.config/panels/mascot.gif` when the user supplies one.
- neofetch shows an image from the same art in kitty.

## Non-goals and anti-goals
No new packages. Do not commit artwork: it has no reuse license. The old `user-profile.png` is not overwritten.

## Approaches
- **Wallhaven art (picked):** best look, personal use only.
- User's own image: waits on a file.
- Free-license art only: nothing suitable found.

## Design
Art lives in `backgrounds/.config/backgrounds/anime/`, listed in `.gitignore`. README links the artwork page so it can be fetched again.

## Verification
Screenshots of desktop, rofi, wlogout, media popup, SDDM test mode and neofetch. hyprlock needs a manual lock.
