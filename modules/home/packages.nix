# Essential command-line utilities. git and gh come from ./git.nix, nh from
# the NixOS module (programs.nh), nano from NixOS defaults.
{ pkgs, ... }:
{
  home.packages = with pkgs; [
    curl
    wget
    ripgrep
    fd
    jq
    zip
    unzip
  ];
}
