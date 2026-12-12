# mydotfiles
My dotfiles

## Install

```sh
cd ~/dotfiles
mkdir -p ~/.local/bin   # so stow links files into it instead of symlinking the whole dir
stow --no-folding fish i3 i3status rofi ghostty tmux fastfetch
```

## Dependencies

```sh
sudo pacman -S stow i3-wm i3status i3lock xss-lock dex rofi ghostty feh picom dunst \
  maim xclip xdotool brightnessctl network-manager-applet libpulse fnm neovim tmux fastfetch
```

- Fish base config comes from `cachyos-fish-config` (preinstalled on CachyOS).
- Screenshots are saved to `~/Pictures/Screenshots` (`mkdir -p` it on a new machine).
