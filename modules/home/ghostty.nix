{
  programs.ghostty = {
    enable = true;
    enableZshIntegration = true;
    settings = {
      theme = "Atom One Dark";
      font-family = "JetBrains Mono";
      font-size = 11;
      window-decoration = "none";
      window-padding-x = 6;
      window-padding-y = 4;
      confirm-close-surface = false;
    };
  };

  # Lets desktop entries with Terminal=true (and GLib apps) open in Ghostty.
  xdg.terminal-exec = {
    enable = true;
    settings.default = [ "com.mitchellh.ghostty.desktop" ];
  };
}
