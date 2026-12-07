{ config, pkgs, lib, ... }:

let
  rebuild-env = pkgs.writeShellScriptBin "rebuild-env" ''
    set -e

    cd /home/meismeric/NixDots

    echo ":: Exporting Noctalia config..."
    mkdir -p noctalia-config
    noctalia config export > noctalia-config/config.toml

    if [ -f "$HOME/.config/winc/config.json" ]; then
      echo ":: Exporting sanitized Winc config..."
      mkdir -p common-conf/winc
      ${pkgs.jq}/bin/jq '.ai.apiKey = ""' "$HOME/.config/winc/config.json" > common-conf/winc/config.json
    fi

    echo ":: Staging changes in Git..."
    git add .

    echo ":: Rebuilding NixOS..."
    sudo nixos-rebuild switch --flake .
  '';
in
{
  home.username = "meismeric";
  home.homeDirectory = "/home/meismeric";
  home.stateVersion = "26.05";

  home.file."Pictures/Wallpapers".source = ./Wallpapers;
  home.file.".zshrc".source = ./common-conf/zsh/.zshrc;

  xdg.dataFile."easyeffects" = {
    source = ./common-conf/easyeffects;
    recursive = true;
  };

  xdg.configFile = {
    "umbriel/config.toml".source = ./umbriel-config/config.toml;
    "noctalia".source = ./noctalia-config;
    "niri/config.kdl".source = ./niri-config/niri.kdl;

    "fish/config.fish".source = ./common-conf/fish/config.fish;
    "foot/foot.ini".source = ./common-conf/foot/foot.ini;
    "kitty".source = ./common-conf/kitty;
    "winc/themes".source = ./common-conf/winc/themes;
    "winc/shell".source = ./common-conf/winc/shell;
    "fastfetch".source = ./common-conf/fastfetch;
    "luciole/config.toml".source = ./common-conf/luciole/config.toml;
  };

  home.activation.wincConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "$HOME/.config/winc/config.json" ]; then
      mkdir -p "$HOME/.config/winc"
      cp "${./common-conf/winc/config.json}" "$HOME/.config/winc/config.json"
      chmod 644 "$HOME/.config/winc/config.json"
    fi
  '';

  home.packages = [
    rebuild-env
  ];

  gtk = {
    enable = true;
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      icon-theme = "Adwaita";
      cursor-theme = "Bibata-Modern-Classic";
      cursor-size = 24;
    };
  };

  home.pointerCursor = {
    gtk.enable = true;
    x11.enable = true;
    name = "Bibata-Modern-Classic";
    package = pkgs.bibata-cursors;
    size = 24;
  };

  programs.git = {
    enable = true;
    settings = {
      user.name = "Spn4x";
      user.email = "164689179+Spn4x@users.noreply.github.com";
      init.defaultBranch = "main";
      pull.rebase = true;
      credential.helper = "store";
      safe.directory = [ "/home/meismeric/NixDots" ];
    };
  };

  programs.home-manager.enable = true;
}