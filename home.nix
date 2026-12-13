{ config, pkgs, lib, ... }:

let
  dot = path: config.lib.file.mkOutOfStoreSymlink "${config.home.homeDirectory}/NixDots/${path}";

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
  home.file.".zshrc".source = dot "common-conf/zsh/.zshrc";

  xdg.dataFile."easyeffects" = {
    source = ./common-conf/easyeffects;
    recursive = true;
  };

  xdg.configFile = {
    "umbriel/config.toml".source = dot "umbriel-config/config.toml";
    "noctalia".source = ./noctalia-config;
    "niri/config.kdl".source = dot "niri-config/niri.kdl";

    "fish/config.fish".source = dot "common-conf/fish/config.fish";
    "foot/foot.ini".source = dot "common-conf/foot/foot.ini";
    "kitty".source = dot "common-conf/kitty";
    "winc/themes".source = dot "common-conf/winc/themes";
    "winc/shell".source = dot "common-conf/winc/shell";
    "fastfetch".source = dot "common-conf/fastfetch";
    "luciole/config.toml".source = dot "common-conf/luciole/config.toml";
  };

  home.activation.wincConfig = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [ ! -f "$HOME/.config/winc/config.json" ]; then
      mkdir -p "$HOME/.config/winc"
      cp "${./common-conf/winc/config.json}" "$HOME/.config/winc/config.json"
      chmod 644 "$HOME/.config/winc/config.json"
    fi
  '';

programs.starship = {
    enable = true;
    enableFishIntegration = true;
    enableZshIntegration = true;
    settings = {
      add_newline = false;
      scan_timeout = 200;

      format = "[╭─\\[ ](yellow)$directory[ \\]](yellow)\n[╰─ ](yellow)$character";

      directory = {
        style = "bold white";
        format = "[󰉋 $path]($style)";
        truncation_length = 3;
        truncate_to_repo = true;
      };

      character = {
        success_symbol = "[](bold cyan) [❯](bold green)";
        error_symbol = "[](bold red) [❯](bold red)";
      };
    };
  };
  
  home.packages = [
    rebuild-env
  ];

gtk = {
    enable = true;
    iconTheme = {
      name = "Papirus-Dark";
      package = pkgs.papirus-icon-theme;
    };
  };

  dconf.settings = {
    "org/gnome/desktop/interface" = {
      color-scheme = "prefer-dark";
      icon-theme = "Papirus-Dark";
      cursor-theme = "Bibata-Modern-Classic";
      cursor-size = 24;
    };
  };

  home.pointerCursor = {
    enable = true;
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