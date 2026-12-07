# HP EliteBook 840 G5: Intel Core i5-8250U, Intel UHD Graphics 620, 14" 1080p.
# hardware.nix is the installer's /etc/nixos/hardware-configuration.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
{
  imports = [
    ./hardware.nix
    ../../modules/nixos/base.nix
  ];

  networking.hostName = "elitebook";
  user.name = "dev";
  # Installed fresh with nothing stateful yet; never change it afterwards.
  system.stateVersion = "26.11";

  time.timeZone = "UTC"; # EDIT: the value from /etc/nixos/configuration.nix
  i18n.defaultLocale = "en_US.UTF-8";
  services.xserver.xkb.layout = "us";

  # Intel's thermal daemon: keeps the i5-8250U from throttling hard under load.
  services.thermald.enable = true;

  # Hardware video decoding (VA-API) on the UHD 620: video in Firefox plays on
  # the GPU's media engine instead of the CPU, which saves a lot of battery.
  hardware.graphics.extraPackages = [ pkgs.intel-media-driver ];

  # OpenAI's official ChatGPT desktop app (its .deb, packaged in nixpkgs).
  # Codex's 1.2 GiB tool runtime is left out of the store: the app downloads
  # it to ~/.cache only when a feature needs it, and runs it through nix-ld
  # (enabled in claude-desktop.nix).
  environment.systemPackages = [ (pkgs.chatgpt.override { skip-primary-runtime = true; }) ];

  home-manager.users.${config.user.name} = {
    programs.git.settings.user = {
      name = "mohamedamine-dev";
      email = "rabii.mohamedamine.dev@gmail.com";
    };

    # Hyprland's "auto" picks 1.5 for this 157 dpi panel, which leaves a
    # 1280x720 desktop. 1.25 gives 1536x864 with text still comfortable.
    wayland.windowManager.hyprland.extraConfig = lib.mkAfter ''
      hl.monitor({ output = "eDP-1", mode = "preferred", position = "auto", scale = 1.25 })
    '';
  };
}
