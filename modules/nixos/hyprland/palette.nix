# Kanagawa Dragon (https://github.com/rebelot/kanagawa.nvim), the colours of
# the desktop. Ghostty and Zed use their own built-in "Kanagawa Dragon"
# themes; terminal tools (bat, btop, fzf, delta, Starship) use the terminal's
# 16 ANSI colours, so everything follows this one palette. Plain data, not an
# option: imported by ./default.nix and ./session.nix.
rec {
  # Backgrounds, darkest first.
  bg0 = "0d0c0c";
  bg1 = "12120f";
  bg = "181616";
  bg2 = "1d1c19";
  bg3 = "282727";
  bg4 = "393836";
  bg5 = "625e5a";

  fg = "c5c9c5";
  fgDim = "a6a69c";
  muted = "737c73";

  red = "c4746e";
  orange = "b6927b";
  yellow = "c4b28a";
  green = "8a9a7b";
  aqua = "8ea4a2";
  blue = "8ba4b0";
  violet = "a292a3";

  accent = blue;

  # The 16 ANSI colours, as in Ghostty's "Kanagawa Dragon", for the Linux
  # console and tuigreet. Colour 0 is the console background.
  ansi = [
    bg
    red
    green
    yellow
    blue
    violet
    aqua
    "c8c093"
    fgDim
    "e46876"
    "87a987"
    "e6c384"
    "7fb4ca"
    "938aa9"
    "7aa89f"
    fg
  ];
}
