# HP EliteBook 840 G5: Intel Core i5-8250U, Intel UHD Graphics 620, 14" 1080p.
# hardware.nix is the installer's /etc/nixos/hardware-configuration.nix.
{ config, pkgs, ... }:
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

  home-manager.users.${config.user.name}.programs.git.settings.user = {
    name = "mohamedamine-dev";
    email = "rabii.mohamedamine.dev@gmail.com";
  };
}
