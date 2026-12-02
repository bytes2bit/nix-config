# Home Manager entry point for the primary user.
{ config, lib, ... }:
{
  imports = [
    ./ai
    ./dev.nix
    ./firefox.nix
    ./ghostty.nix
    ./git.nix
    ./packages.nix
    ./shell.nix
    ./zed.nix
  ];

  home.stateVersion = lib.mkDefault "26.11";

  xdg = {
    enable = true;
    mimeApps.enable = true;
  };

  # User-level secrets (sops-nix Home Manager module). Inert until
  # sops.secrets is declared; see docs/secrets.md.
  sops.age.keyFile = "${config.xdg.configHome}/sops/age/keys.txt";
}
