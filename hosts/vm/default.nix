# QEMU virtual machine: the CI/test host and a safe place to try the desktop.
# Run it with `make vm` (log in as dev / dev). Not for physical hardware.
{ config, modulesPath, ... }:
{
  imports = [
    (modulesPath + "/virtualisation/qemu-vm.nix")
    ../../modules/nixos/base.nix
  ];

  nixpkgs.hostPlatform = "x86_64-linux";
  networking.hostName = "vm";
  user.name = "dev";
  system.stateVersion = "26.11";

  time.timeZone = "UTC";
  i18n.defaultLocale = "en_US.UTF-8";
  services.xserver.xkb.layout = "us";

  # Throwaway VM login. Real hosts set passwords with `passwd`, never in Nix.
  users.users.${config.user.name}.initialPassword = "dev";

  home-manager.users.${config.user.name}.programs.git.settings.user = {
    name = "Dev VM";
    email = "dev@example.invalid";
  };

  virtualisation = {
    memorySize = 6144;
    cores = 4;
    diskSize = 16384;
    # virtio-gpu gives Hyprland a DRM device; Mesa renders in software.
    qemu.options = [
      "-vga none"
      "-device virtio-gpu-pci"
    ];
  };
}
