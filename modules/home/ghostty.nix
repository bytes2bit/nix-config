{ config, ... }:
{
  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      # Same palette as the desktop (modules/nixos/hyprland/palette.nix).
      theme = "Kanagawa Dragon";
      font-family = "JetBrains Mono";
      font-size = 11;
      window-decoration = "none";
      window-padding-x = 12;
      window-padding-y = 10;
      window-padding-balance = true;
      cursor-style = "bar";
      # A blinking cursor redraws twice a second for nothing.
      cursor-style-blink = false;
      mouse-hide-while-typing = true;
      confirm-close-surface = false;
      resize-overlay = "never";
      # Every window shares one process (and its memory and font cache).
      gtk-single-instance = true;
      # That process is Ghostty's systemd service (below). Starting GTK,
      # libadwaita and OpenGL takes 1.5-2 s of CPU on this class of laptop;
      # a resident instance (~50 MB) opens a window in ~0.2 s.
      quit-after-last-window-closed = false;
    };
  };

  # Home Manager installs Ghostty's unit but does not enable it; without this
  # the first terminal of every session is a cold start. If the service is
  # down, `ghostty +new-window` starts it through D-Bus activation.
  xdg.configFile."systemd/user/graphical-session.target.wants/app-com.mitchellh.ghostty.service".source =
    "${config.programs.ghostty.package}/share/systemd/user/app-com.mitchellh.ghostty.service";

  # Lets desktop entries with Terminal=true (and GLib apps) open in Ghostty.
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "com.mitchellh.ghostty.desktop" ];
  };
}
