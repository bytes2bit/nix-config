# HP EliteBook 840 G5: Intel Core i5-8250U, Intel UHD Graphics 620, 14" 1080p.
# hardware.nix is the installer's /etc/nixos/hardware-configuration.nix.
{ config, ... }:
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

  # EDIT: if the disk is encrypted, paste the boot.initrd.luks.devices and
  # boot.initrd.secrets lines from /etc/nixos/configuration.nix here.

  home-manager.users.${config.user.name}.programs.git.settings.user = {
    name = "mohamedamine-dev"; # EDIT
    email = "rabii.mohamedamine.dev@gmail.com"; # EDIT
  };
}
