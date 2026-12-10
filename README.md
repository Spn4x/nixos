# NixDots

My NixOS + Home Manager config.

## Screenshots

![Desktop](./screenshots/desktop.png)
![Apps Open](./screenshots/appsopen.png)

## Setup

- OS: NixOS 26.11 (zen kernel)
- WM: Niri / Umbriel
- Bar / Shell: Noctalia
- File Manager: Luciole
- Terminal: Foot / Kitty
- Shell: Fish / Zsh
- Editor: Winc
- Audio: PipeWire + EasyEffects

## Files

- `flake.nix`, `configuration.nix`: system packages, services, drivers
- `home.nix`: home manager symlinks and `rebuild-env`
- `niri-config/`: niri config files
- `umbriel-config/`: umbriel config files
- `noctalia-config/`: exported noctalia config
- `Wallpapers/`: wallpapers linked to `~/Pictures/Wallpapers`
- `common-conf/`: app configs (fish, zsh, foot, kitty, fastfetch, luciole, easyeffects, winc)

## Rebuild

Syncs Noctalia/Winc configs, stages changes, and rebuilds:

```sh
rebuild-env
```

Fresh install:

```sh
git clone https://github.com/Spn4x/nixos.git ~/NixDots
cd ~/NixDots
sudo nixos-rebuild switch --flake .#nixos
```