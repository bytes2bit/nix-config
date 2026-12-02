# Claude Desktop with its Claude Code tab.
{ pkgs, ... }:
{
  environment.systemPackages = [ (pkgs.callPackage ../../pkgs/claude-desktop/package.nix { }) ];

  # Claude Desktop downloads and auto-updates its own Claude Code binary into
  # ~/.config/Claude/claude-code/<version>/. That binary is built for generic
  # Linux (it expects /lib64/ld-linux-x86-64.so.2), so NixOS needs nix-ld to
  # run it. Zed's and uv's downloaded binaries benefit from the same shim.
  programs.nix-ld.enable = true;
}
