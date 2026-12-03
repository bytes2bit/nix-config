# The wallpaper, drawn from the palette at build time: soft light in the
# accent colours behind two flowing ribbons, on near-black, with faint grain.
# Change palette.nix and the wallpaper follows.
{ pkgs, palette }:
let
  c = palette;
  svg = pkgs.writeText "wallpaper.svg" ''
    <svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 2560 1440">
      <defs>
        <linearGradient id="base" x1="0" y1="0" x2="1" y2="1">
          <stop offset="0" stop-color="#101026"/>
          <stop offset="1" stop-color="#${c.bg0}"/>
        </linearGradient>
        <linearGradient id="ribbon" x1="0" y1="1" x2="1" y2="0">
          <stop offset="0" stop-color="#${c.blue}"/>
          <stop offset="0.55" stop-color="#${c.violet}"/>
          <stop offset="1" stop-color="#${c.pink}"/>
        </linearGradient>
        <linearGradient id="ribbon2" x1="0" y1="0" x2="1" y2="0">
          <stop offset="0" stop-color="#${c.aqua}" stop-opacity="0.9"/>
          <stop offset="0.6" stop-color="#${c.blue}" stop-opacity="0.8"/>
          <stop offset="1" stop-color="#${c.violet}" stop-opacity="0.2"/>
        </linearGradient>
        <filter id="glow" x="-50%" y="-50%" width="200%" height="200%">
          <feGaussianBlur stdDeviation="140"/>
        </filter>
        <!-- Faint grain hides the banding of wide 8-bit gradients. -->
        <filter id="grain" x="0" y="0" width="100%" height="100%">
          <feTurbulence type="fractalNoise" baseFrequency="0.9" numOctaves="2" seed="7"/>
          <feColorMatrix values="0 0 0 0 1  0 0 0 0 1  0 0 0 0 1  0 0 0 0.045 0"/>
        </filter>
        <filter id="soft" x="-10%" y="-10%" width="120%" height="120%">
          <feGaussianBlur stdDeviation="10"/>
        </filter>
      </defs>
      <rect width="2560" height="1440" fill="url(#base)"/>
      <g filter="url(#glow)">
        <ellipse cx="700" cy="1150" rx="760" ry="520" fill="#${c.blue}" opacity="0.55"/>
        <ellipse cx="1750" cy="520" rx="700" ry="460" fill="#${c.violet}" opacity="0.42"/>
        <ellipse cx="2300" cy="1350" rx="520" ry="300" fill="#${c.pink}" opacity="0.18"/>
      </g>
      <g filter="url(#soft)">
        <path fill="url(#ribbon)" opacity="0.85" d="M -100 1180 C 500 900, 900 1350, 1450 980 S 2250 520, 2700 640 L 2700 820 C 2250 700, 1900 1100, 1450 1190 S 500 1150, -100 1380 Z"/>
        <path fill="url(#ribbon2)" opacity="0.55" d="M -100 1330 C 600 1060, 1100 1420, 1650 1180 S 2350 860, 2700 960 L 2700 1040 C 2300 960, 2000 1300, 1600 1340 S 600 1300, -100 1460 Z"/>
      </g>
      <path fill="none" stroke="#ffffff" stroke-opacity="0.22" stroke-width="2" d="M -100 1180 C 500 900, 900 1350, 1450 980 S 2250 520, 2700 640"/>
      <rect width="2560" height="1440" filter="url(#grain)"/>
    </svg>
  '';
in
pkgs.runCommand "wallpaper.png" { nativeBuildInputs = [ pkgs.resvg ]; } ''
  resvg --width 2560 --height 1440 ${svg} $out
''
