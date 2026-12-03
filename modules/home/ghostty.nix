{
  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      # Same palette as the desktop (modules/nixos/hyprland/palette.nix).
      theme = "Apple System Colors";
      font-family = "JetBrains Mono";
      font-size = 11;
      window-decoration = "none";
      window-padding-x = 14;
      window-padding-y = 12;
      window-padding-balance = true;
      cursor-style = "bar";
      # A blinking cursor redraws twice a second for nothing.
      cursor-style-blink = false;
      mouse-hide-while-typing = true;
      confirm-close-surface = false;
      resize-overlay = "never";
      # Every window shares one process (and its memory and font cache).
      gtk-single-instance = true;
    };
  };

  # Lets desktop entries with Terminal=true (and GLib apps) open in Ghostty.
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "com.mitchellh.ghostty.desktop" ];
  };
}
