# The desktop's colours: a macOS-style dark appearance. Greys are the dark
# system greys, accents the dark system colours, and the ANSI colours match
# Ghostty's built-in "Apple System Colors" theme, so terminal tools (bat,
# btop, fzf, delta, Starship) follow. Plain data, not an option: imported by
# ./default.nix and ./session.nix.
rec {
  # Backgrounds, darkest first.
  bg0 = "0b0b0d";
  bg1 = "161618";
  bg = "1e1e1e";
  bg2 = "2c2c2e";
  bg3 = "3a3a3c";
  bg4 = "48484a";
  bg5 = "636366";

  fg = "f5f5f7";
  fgDim = "c7c7cc";
  muted = "8e8e93";

  red = "ff453a";
  orange = "ff9f0a";
  yellow = "ffd60a";
  green = "32d74b";
  aqua = "64d2ff";
  blue = "0a84ff";
  violet = "bf5af2";
  pink = "ff375f";

  accent = blue;

  # The 16 ANSI colours of Ghostty's "Apple System Colors", for the Linux
  # console and tuigreet. Colour 0 is the console background.
  ansi = [
    bg
    "cc372e"
    "26a439"
    "cdac08"
    "0869cb"
    "9647bf"
    "479ec2"
    "98989d"
    "464646"
    red
    green
    yellow
    blue
    violet
    "76d6ff"
    "ffffff"
  ];
}
