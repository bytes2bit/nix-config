# The wallpaper, drawn from the palette at build time: a low sun behind three
# layers of waves. Flat colours keep the PNG small. Change palette.nix and the
# wallpaper follows.
{ pkgs, palette }:
let
  c = palette;
  svg = pkgs.writeText "wallpaper.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2560 1440">
      <defs>
        <linearGradient id="sky" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#${c.bg0}"/>
          <stop offset="1" stop-color="#${c.bg2}"/>
        </linearGradient>
        <linearGradient id="sun" x1="0" y1="0" x2="0" y2="1">
          <stop offset="0" stop-color="#${c.red}"/>
          <stop offset="1" stop-color="#${c.orange}"/>
        </linearGradient>
        <radialGradient id="glow">
          <stop offset="0" stop-color="#${c.red}" stop-opacity="0.22"/>
          <stop offset="1" stop-color="#${c.red}" stop-opacity="0"/>
        </radialGradient>
      </defs>
      <rect width="2560" height="1440" fill="url(#sky)"/>
      <circle cx="1820" cy="930" r="760" fill="url(#glow)"/>
      <circle cx="1820" cy="930" r="230" fill="url(#sun)" opacity="0.92"/>
      <path fill="#${c.bg3}" d="M0 1010 Q 160 950 320 1010 T 640 1010 T 960 1010 T 1280 1010 T 1600 1010 T 1920 1010 T 2240 1010 T 2560 1010 V 1440 H 0 Z"/>
      <path fill="#${c.bg2}" d="M0 1130 Q 200 1070 400 1130 T 800 1130 T 1200 1130 T 1600 1130 T 2000 1130 T 2400 1130 T 2800 1130 V 1440 H 0 Z"/>
      <path fill="#${c.bg1}" d="M0 1270 Q 130 1225 260 1270 T 520 1270 T 780 1270 T 1040 1270 T 1300 1270 T 1560 1270 T 1820 1270 T 2080 1270 T 2340 1270 T 2600 1270 V 1440 H 0 Z"/>
    </svg>
  '';
in
pkgs.runCommand "wallpaper.png" { nativeBuildInputs = [ pkgs.resvg ]; } ''
  resvg --width 2560 --height 1440 ${svg} $out
''
