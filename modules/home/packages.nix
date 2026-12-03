# Essential command-line utilities. git, gh, delta and lazygit come from
# ./git.nix; fzf, zoxide, eza, bat, btop and fastfetch from ./shell.nix; nh from
# the NixOS module (programs.nh); nano from NixOS defaults.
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
    # Where the battery goes: per-process power use and wakeups.
    powertop
  ];
}
