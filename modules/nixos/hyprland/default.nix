# Hyprland desktop (system side). The user session lives in ./session.nix.
{
  config,
  lib,
  pkgs,
  ...
}:
let
  c = import ./palette.nix;
in
{
  home-manager.users.${config.user.name}.imports = [ ./session.nix ];

  # UWSM runs Hyprland as a systemd session, so graphical-session.target
  # starts the Home Manager services (Waybar, Mako, Hypridle, Hyprpaper, ...).
  programs.hyprland = {
    enable = true;
    withUWSM = true;
  };
  # The daemon behind `uwsm-app` (the launcher, keybindings, Waybar). It
  # otherwise starts on the first launch, which then takes a second longer.
  # Wanted from the target, not declared under systemd.user.services: that
  # would add NixOS's minimal PATH to the daemon, which then finds no apps.
  systemd.user.targets.graphical-session.wants = [ "wayland-wm-app-daemon.service" ];

  services.greetd = {
    enable = true;
    settings.default_session.command = lib.concatStringsSep " " [
      (lib.getExe pkgs.tuigreet)
      "--time"
      "--remember"
      "--asterisks"
      "--window-padding 2"
      "--container-padding 2"
      # ANSI colour names, drawn from console.colors below.
      "--theme 'border=blue;title=blue;greet=white;prompt=blue;input=white;time=gray;action=gray;button=yellow;container=black;text=white'"
      "--cmd 'uwsm start hyprland-uwsm.desktop'"
    ];
  };

  # The console (and so the greeter) uses the desktop palette.
  console.colors = c.ansi;

  # File chooser and appearance settings for GTK/Electron apps; screen
  # sharing comes from xdg-desktop-portal-hyprland (added by programs.hyprland).
  xdg.portal.extraPortals = [ pkgs.xdg-desktop-portal-gtk ];

  # Secret Service for Claude Desktop, gh and Firefox. Unlocked at login.
  services.gnome.gnome-keyring.enable = true;
  security.pam.services.greetd.enableGnomeKeyring = true;
  security.pam.services.hyprlock = { };

  # NixOS turns on speech-dispatcher for every graphical desktop; nothing here
  # uses text-to-speech, and its voices add ~0.7 GiB to the closure.
  services.speechd.enable = false;

  programs.thunar.enable = true;
  services.gvfs.enable = true; # Trash and removable drives in Thunar

  # Appearance defaults. GTK3 on Wayland, libadwaita, and (through the GTK
  # portal) Electron and Firefox read GSettings, not gtk settings.ini. A system
  # database works from the first login; users can still override it.
  programs.dconf = {
    enable = true;
    profiles.user.databases = [
      {
        settings."org/gnome/desktop/interface" = {
          color-scheme = "prefer-dark";
          accent-color = "slate";
          gtk-theme = "adw-gtk3-dark";
          icon-theme = "Papirus-Dark";
          cursor-theme = "Bibata-Modern-Ice";
          cursor-size = lib.gvariant.mkInt32 24;
          font-name = "Adwaita Sans 11";
          document-font-name = "Adwaita Sans 11";
          monospace-font-name = "JetBrains Mono 11";
        };
      }
    ];
  };

  # Run Electron apps (Claude Desktop) natively on Wayland.
  environment.sessionVariables.NIXOS_OZONE_WL = "1";

  # Adwaita Sans for interfaces, JetBrains Mono for code, Noto for every other
  # script and emoji, and the Nerd Font symbols (icons in Waybar, eza,
  # Starship) as a fallback for all of them.
  fonts = {
    packages = with pkgs; [
      adwaita-fonts
      jetbrains-mono
      nerd-fonts.symbols-only
      noto-fonts
      noto-fonts-color-emoji
    ];
    fontconfig.defaultFonts = {
      sansSerif = [
        "Adwaita Sans"
        "Noto Sans"
      ];
      serif = [ "Noto Serif" ];
      monospace = [
        "JetBrains Mono"
        "Symbols Nerd Font Mono"
      ];
      emoji = [ "Noto Color Emoji" ];
    };
  };
}
