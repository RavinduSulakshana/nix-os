# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{ config, pkgs, lib, ... }:

let
  # Rex, the remote-access server, as a prebuilt flake from Superlogical.
  # Pinned to an immutable per-release URL rather than the stable channel URL,
  # which always serves the newest release. A classic (non-flake) config has no
  # flake.lock, so the channel URL would let any rebuild upgrade Rex silently.
  # To upgrade, bump the version here deliberately.
  # Requires nix.settings.experimental-features, set below.
  rex = builtins.getFlake "https://pkgs.superlogical.com/rex/nix/stable/1.0.1.tar.gz";

  # Herdr, a terminal multiplexer for coding agents. Not in nixpkgs, so this is
  # the official release binary, pinned by hash.
  # To upgrade, change the version and the hash (GitHub lists it per release file).
  herdr = pkgs.runCommand "herdr-0.9.5" { } ''
    install -Dm755 ${pkgs.fetchurl {
      url = "https://github.com/herdrdev/herdr/releases/download/v0.9.5/herdr-linux-x86_64";
      sha256 = "14d9e8bc8b4a9e0118d77c32266f76d461f09b40342eb23752960bd89f59929d";
    }} $out/bin/herdr
  '';
in

{
  imports =
    [ # Include the results of the hardware scan.
      ./hardware-configuration.nix
      rex.nixosModules.default
    ];

  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;

  # Use latest kernel.
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "nixos"; # Define your hostname.
  # networking.wireless.enable = true;  # Enables wireless support via wpa_supplicant.

  # Configure network proxy if necessary
  # networking.proxy.default = "http://user:password@proxy:port/";
  # networking.proxy.noProxy = "127.0.0.1,localhost,internal.domain";

  # Enable networking
  networking.networkmanager.enable = true;

  # Set your time zone.
  time.timeZone = "Asia/Colombo";

  # Select internationalisation properties.
  i18n.defaultLocale = "en_US.UTF-8";

  # Enable the GNOME Desktop Environment.
  services.displayManager.gdm.enable = true;
  services.desktopManager.gnome.enable = true;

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
    # If you want to use JACK applications, uncomment this
    #jack.enable = true;

    # Use the WirePlumber session manager
    #wireplumber.enable = true;
  };

  # Enable touchpad support (enabled default in most desktopManager).
  # services.libinput.enable = true;

  # Define a user account. Don't forget to set a password with ‘passwd’.
  users.users."ravindu" = {
    isNormalUser = true;
    description = "Ravindu Sulakshana";
    extraGroups = [ "networkmanager" "wheel" "docker" "rex" ];
    packages = with pkgs; [
    #  thunderbird
    ];
  };

  # Install firefox.
  programs.firefox.enable = true;

  # LocalSend - cross-platform AirDrop alternative.
  # openFirewall (default true) opens TCP+UDP 53317 for discovery and transfers.
  programs.localsend = {
    enable = true;
    openFirewall = true;
  };

  # Flakes are required for the builtins.getFlake call at the top of this file.
  nix.settings.experimental-features = [ "nix-command" "flakes" ];

  # Rex - shared server mode. Runs one server as the 'rex' account on
  # /run/rex/server.sock (a unix socket, so no firewall port is opened).
  # Members of the 'rex' group may connect.
  services.rex.enable = true;

  # System-wide Tailscale daemon (tailscaled) and the `tailscale` CLI.
  # Separate from Rex's embedded tsnet node, which already uses hostname "nixos".
  services.tailscale.enable = true;

  # This laptop acts as a Rex server that the MacBook reaches over the
  # tailnet, so it must stay awake with the lid shut. Idle suspend is turned
  # off separately, in GNOME's own power settings (a per-user dconf key).
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  # Allow unfree packages
  nixpkgs.config.allowUnfree = true;

nixpkgs.config.permittedInsecurePackages = [
  "openssl-1.1.1w"
];

  # List packages installed in system profile.
  # You can use https://search.nixos.org/ to find more packages (and options).
  environment.systemPackages = with pkgs; [
     vim # Do not forget to add an editor to edit configuration.nix! The Nano editor is also installed by default.
     wget
     git
     gh
     herdr
     firefox
     vscode
     htop
     # nixpkgs stable lags behind; pin to the official release manifest.
     # To upgrade: replace claude-code-manifest.json with
     # https://downloads.claude.ai/claude-code-releases/<version>/manifest.json
     (claude-code.override { manifest = lib.importJSON ./claude-code-manifest.json; })
     gemini-cli
     ranger
     slack
     pnpm
     sublime4
     python3
     python3Packages.pip
     nodejs
     ripgrep
     fzf
     ghostty
     google-cloud-sdk
   ];

  # Ghostty's font-family is JetBrainsMono Nerd Font
  fonts.packages = [ pkgs.nerd-fonts.jetbrains-mono ];

  environment.shellAliases = {
    rebuild = "sudo nixos-rebuild switch";
  };

  # Enable Bluetooth
  hardware.bluetooth.enable = true;
  hardware.bluetooth.powerOnBoot = true;

  # Enable Docker
  virtualisation.docker.enable = true;
  
  # Enable Nix Dynamic Loader (for Claude Code and VS Code extensions)
  programs.nix-ld.enable = true;

  # Some programs need SUID wrappers, can be configured further or are
  # started in user sessions.
  # programs.mtr.enable = true;
  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # List services that you want to enable:

  # Enable the OpenSSH daemon.
  services.openssh = {
    enable = true;
    openFirewall = true;
    settings = {
      PasswordAuthentication = false;
      KbdInteractiveAuthentication = false;
      PermitRootLogin = "no";
    };
  };

  # Open ports in the firewall.
  # networking.firewall.allowedTCPPorts = [ ... ];
  # networking.firewall.allowedUDPPorts = [ ... ];
  # Or disable the firewall altogether.
  # networking.firewall.enable = false;

  # Copy the NixOS configuration file and link it from the resulting system
  # (/run/current-system/configuration.nix). This is useful in case you
  # accidentally delete configuration.nix.
  # system.copySystemConfiguration = true;

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?

}
