{ config, pkgs, inputs, freesmlauncher, ... }:

let
  pt = import inputs.nixpkgs-pt {
    inherit (pkgs) system;
    config.allowUnfree = true;
  };
  unstable = import inputs.nixpkgs-unstable {
    inherit (pkgs) system;
    config.allowUnfree = true;
  };
wincLibs = with pkgs; [
    wayland
    libxkbcommon
    libx11
    libxcb
    libxcursor
    libxi
    libxrandr
    fontconfig
    freetype
    libGL
    vulkan-loader
    dbus
    stdenv.cc.cc.lib
  ];

  winc = pkgs.stdenv.mkDerivation rec {
    pname = "winc";
    version = "0.3.798";

  src = pkgs.fetchurl {
      url = "https://github.com/DEEIX-AI/Winc/releases/download/v${version}/winc-${version}-1-x86_64.pkg.tar.zst";
      hash = "sha256:7d3a857dbe7b7b102c55b0b0e09e3aca41b1695a34b0ddf1277eb6f625ff0a53";
    };

    nativeBuildInputs = with pkgs; [
      zstd
      autoPatchelfHook
    ];

    buildInputs = wincLibs;

    # Patches dlopen() paths directly into the binary without touching terminal env vars
    appendRunpaths = [
      (pkgs.lib.makeLibraryPath wincLibs)
    ];

    dontUnpack = true;

    installPhase = ''
      runHook preInstall

      zstd -dc $src | tar -xf -
      mkdir -p $out/bin $out/share
      cp -r usr/bin/* $out/bin/
      cp -r usr/share/* $out/share/

      for f in $out/share/applications/*.desktop; do
        substituteInPlace "$f" --replace-quiet "/usr/bin/winc" "winc"
      done

      runHook postInstall
    '';
  };
in

let
  # Custom Flake Apps Group
  custom = [
    inputs.zen-browser.packages.${pkgs.system}.default
    inputs.noctalia.packages.${pkgs.stdenv.hostPlatform.system}.default
    inputs.freesmlauncher.packages.${pkgs.system}.freesmlauncher
    inputs.luciole.packages.${pkgs.stdenv.hostPlatform.system}.default
  ];
in
{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      ./bluetooth-share.nix 
      inputs.umbriel.nixosModules.default
      inputs.noctalia-greeter.nixosModules.default
    ];

  # Bootloader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelParams = [
    "i915.enable_psr=0"
    "i8042.reset=1"
    "i8042.nomux=1"
    "i8042.nopnp=1"
    "psmouse.synaptics_intertouch=0"
  ];

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_zen;

  networking.hostName = "mythix";

  # Enable networking
  networking.networkmanager.enable = true;
  programs.nm-applet.enable = false;
  services.power-profiles-daemon.enable = true;

  # Enable TLP with battery charge thresholds
  services.tlp = {
    enable = false;
    settings = {
      START_CHARGE_THRESH_BAT0 = 78;
      STOP_CHARGE_THRESH_BAT0 = 80;

      SATA_LINKPWR_ON_AC = "max_performance";
      SATA_LINKPWR_ON_BAT = "max_performance"; 
      
      CPU_ENERGY_PERF_POLICY_ON_AC = "balance_performance";
      CPU_ENERGY_PERF_POLICY_ON_BAT = "balance_power";
    };
  };
      
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = false;
  services.blueman.enable = false; 
  services.upower.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Manila";

  # Select internationalisation properties.
 i18n.defaultLocale = "en_PH.UTF-8";

  i18n.extraLocaleSettings = {
    LC_ADDRESS = "en_PH.UTF-8";
    LC_IDENTIFICATION = "en_PH.UTF-8";
    LC_MEASUREMENT = "en_PH.UTF-8";
    LC_MONETARY = "en_PH.UTF-8";
    LC_NAME = "en_PH.UTF-8";
    LC_NUMERIC = "en_PH.UTF-8";
    LC_PAPER = "en_PH.UTF-8";
    LC_TELEPHONE = "en_PH.UTF-8";
    LC_TIME = "en_PH.UTF-8";
  };

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;

  services.displayManager.noctalia-greeter = {
    enable = false;
    passwordless-sync-users = [ "meismeric" ];
    settings = {
      keyboard.layout = "us";
      cursor = {
        theme = "Bibata-Modern-Ice";
        size = 24;
        path = pkgs.bibata-cursors;
      };
    };
  };
  services.desktopManager.gnome.enable = true;
  services.openssh.enable = true;

  # Run all appimages natively
  programs.appimage.enable = true;
  programs.appimage.binfmt = true;
  

environment.gnome.excludePackages = with pkgs; [
    epiphany       
    gnome-software
    gnome-contacts 
    gnome-music
    gnome-weather
    gnome-tour
    gnome-characters
    gnome-connections
    gnome-logs
    gnome-font-viewer
  ];

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
  };

  programs.zsh.enable = true;
  programs.fish.enable = true;
  programs.firefox.enable = false;
  programs.niri.enable = true;
  programs.kdeconnect.enable = true;
  nixpkgs.config.allowUnfree = true;


  virtualisation.waydroid.enable = false;
  networking.nftables.enable = false;
  networking.firewall.enable = false;

  services.thermald.enable = false;
  services.throttled.enable = true;
  programs.gpu-screen-recorder.enable = false;
  programs.nix-ld.enable = true;
  virtualisation.docker.enable = false;

  services.mysql = {
      enable = true;
      package = pkgs.mysql84;
      initialDatabases = [
        { name = "dev_db"; }
      ];
      ensureUsers = [
        {
          name = "devuser";
          ensurePermissions = {
            "dev_db.*" = "ALL PRIVILEGES";
          };
        }
      ];
    };

  services.sunshine = {
  enable = true;
  autoStart = true;
  capSysAdmin = true; 
  openFirewall = true; 
};
programs.umbriel.enable = true;

  hardware.uinput.enable = true;
  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver # iHD driver for 8th Gen (UHD 620)
      intel-vaapi-driver      
      libva
      libva-utils
    ];
  };

  boot.kernel.sysctl = {
    "vm.swappiness" = 180;
    "vm.watermark_boost_factor" = 0;
    "vm.watermark_scale_factor" = 125;
    "vm.page-cluster" = 0;
  };

  users.groups.fan_ctl = { };
  systemd.tmpfiles.rules = [
    "z /proc/acpi/ibm/fan 0664 root fan_ctl -"
  ];
  
  users.users."meismeric" = {
    isNormalUser = true;
    uid = 1001;
    description = "Meismeric";
    shell = pkgs.fish;
    extraGroups = [ "networkmanager" "wheel" "video" "render" "input" "uinput" "docker" "fan_ctl"];
    packages = with pkgs; [];
  };

  
  services.udev.extraRules = ''
    KERNEL=="uinput", SUBSYSTEM=="misc", OPTIONS+="static_node=uinput", TAG+="uaccess", MODE="0660", GROUP="uinput"
    ACTION=="add|bind", SUBSYSTEM=="platform", DRIVER=="thinkpad_acpi", RUN+="${pkgs.coreutils}/bin/chgrp fan_ctl /proc/acpi/ibm/fan", RUN+="${pkgs.coreutils}/bin/chmod 0664 /proc/acpi/ibm/fan"
  '';

xdg.mime.defaultApplications = {
  "inode/directory" = "dev.noctalia.luciole.desktop";
};


environment.systemPackages = (with pkgs; [
     # --- Unstable ---
     #unstable.umbriel  
     winc

     # --- b1 ---
     spotiflac
     obsidian
     easyeffects
     #lutris
     #beeper
     discord
     gnome-sound-recorder
     mission-center

     # --- b2 ---
     vscode
     obs-studio  
     android-tools
     #  waydroid
     #gnome-tweaks
     nwg-look
     scrcpy
     aichat

     # --- b3 ---
     brave
     #onlyoffice-desktopeditors
     mysql-workbench
     #localsend
     
     pt.cisco-packet-tracer_9

     # --- b4 ---
     jdk
     mysql84
     gcc
     nodejs
     godot_4
     playerctl
     python3
     emmet-language-server
     phpactor

     # PHP + MySQL extensions + Composer
     (php.buildEnv {
       extensions = ({ enabled, all }: enabled ++ (with all; [
         mysqli
         pdo_mysql
         mbstring
         curl
         zip
         openssl
       ]));
       extraConfig = ''
         memory_limit = 512M
         upload_max_filesize = 64M
         post_max_size = 64M
       '';
     })
     phpPackages.composer

     fastfetch
     ncdu
     bibata-cursors    
     phinger-cursors  
     vanilla-dmz 
     foot
     btop
     cava
     gparted
     dysk
     git
     gnumake
     live-server
     xwayland-satellite
     cbonsai
     ncdu
     tree
     
     iw
     qrencode
     nix-search-tv
     fzf
     xdg-utils

     # --- commented ---
     # fastfetch
     # ncdu
     # bibata-cursors    
     # phinger-cursors  
     # vanilla-dmz 
     # foot
     # btop
     # cava
     # gparted
     # dysk
     # git
     # gnumake
     # live-server
     # xwayland-satellite
     # gnome-tweaks     
     # spotify
     # gpu-screen-recorder-gtk
     # wine
     # android-studio
     # jetbrains.idea
     
     adwaita-icon-theme
     hicolor-icon-theme
     gnome-themes-extra
     papirus-icon-theme
   ]) ++ custom;
   
   environment.etc."xdg/gtk-3.0/settings.ini".text = ''
      [Settings]
      gtk-icon-theme-name=Papirus-Dark
    '';
    
    # programs.dconf.profiles.user.databases = [
    #   {
    #     lockAll = true;
    #     settings."org/gnome/desktop/interface" = {
    #       icon-theme = "Papirus-Dark";
    #     };
    #   }
    # ];
  
  # Fonts Configuration
  fonts.fontDir.enable = true;
  fonts.packages = with pkgs; [
    inter
    jetbrains-mono
    nerd-fonts.jetbrains-mono
    nerd-fonts.fira-code

    
    corefonts
    vista-fonts
    noto-fonts
    #noto-fonts-cjk-sans
    #noto-fonts-cjk-serif
    noto-fonts-color-emoji
    liberation_ttf

    stix-two
    dejavu_fonts
  ];
  

  fonts.fontconfig = {
  enable = true;
  defaultFonts = {
      sansSerif = [ "Inter" "Noto Sans" "Noto Sans CJK JP" ];
      serif     = [ "Noto Serif" "Noto Serif CJK JP" ];
      monospace = [ "JetBrainsMono Nerd Font" "Noto Sans Mono CJK JP" ];
      emoji     = [ "Noto Color Emoji" ];
    };
  };
  
  services.fstrim.enable = true;

  fileSystems."/var/lib/flatpak" = {
  device = "/home/.flatpak-system";
  fsType = "none";
  options = [ "bind" ];
  depends = [ "/home" ];
  };

  # Declarative Flatpaks
  services.flatpak.uninstallUnmanaged = true;
  services.flatpak.enable = true;
  services.flatpak.packages = [
    "org.vinegarhq.Sober"
    "io.mrarm.mcpelauncher"
    "org.localsend.localsend_app"
    "net.lutris.Lutris"
    "io.github.hedge_dev.hedgemodmanager"
    "app.rufin.rufin"
    "com.collaboraoffice.Office"
  ];

  environment.sessionVariables = {
    XCURSOR_THEME = "Bibata-Modern-Ice";
    XCURSOR_SIZE = "24";
    LIBVA_DRIVER_NAME = "iHD";
    RUST_SRC_PATH = "${pkgs.rust.packages.stable.rustPlatform.rustLibSrc}";
  };


    zramSwap = {
    enable = true;
    algorithm = "zstd";
    memoryPercent = 50; 
    priority = 100;
  };
  
  boot.extraModprobeConfig = ''
    options thinkpad_acpi fan_control=1
  '';


  system.stateVersion = "26.05"; 
  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    auto-optimise-store = true;
    
    # Bypasses local compilation for Noctalia
    extra-substituters = [
      "https://noctalia.cachix.org"
      "https://freesmlauncher.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "freesmlauncher.cachix.org-1:hX0BqSt13djXVbhagJ6toEEBA15xxZPWwKGpYksuiQ0="
    ];
  };

  boot.loader.systemd-boot.configurationLimit = 1;

  nix.gc = {
    automatic = true;
    dates = "daily";
  };
  
  systemd.services.nix-gc.wants = [ "nix-gen-gc.service" ];
  systemd.services.nix-gen-gc = {
  description = "Delete all old NixOS generations except current";
  script = "exec ${config.nix.package.out}/bin/nix-env --profile /nix/var/nix/profiles/system --delete-generations old";
  serviceConfig.Type = "oneshot";
};
}