# Hyprland user session (Home Manager): compositor config, bar, launcher,
# notifications, lock, idle, wallpaper and GTK appearance.
{
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  # One Dark, matching Zed's default dark theme and Ghostty's "Atom One Dark".
  c = {
    bg = "282c34";
    bgDark = "21252b";
    line = "3e4451";
    fg = "abb2bf";
    muted = "5c6370";
    accent = "61afef";
    red = "e06c75";
  };
  font = "JetBrains Mono";
  wallpaper = ../../../assets/wallpaper.png;

  screenshot = pkgs.writeShellApplication {
    name = "screenshot";
    runtimeInputs = with pkgs; [
      grim
      slurp
      wl-clipboard
      libnotify
    ];
    text = ''
      dir="''${XDG_PICTURES_DIR:-$HOME/Pictures}/Screenshots"
      file="$dir/$(date +%Y-%m-%d_%H-%M-%S).png"
      mkdir -p "$dir"
      case "''${1:-region}" in
        region) grim -g "$(slurp)" "$file" ;;
        screen) grim "$file" ;;
        *) echo "usage: screenshot [region|screen]" >&2; exit 2 ;;
      esac
      wl-copy --type image/png < "$file"
      notify-send --app-name=screenshot "Screenshot saved" "$file"
    '';
  };

  xkb = osConfig.services.xserver.xkb;
in
{
  wayland.windowManager.hyprland = {
    enable = true;
    # Installed by programs.hyprland (NixOS); UWSM owns the systemd session.
    package = null;
    portalPackage = null;
    systemd.enable = false;
    configType = "lua";
    extraConfig = ''
      local xkb = { layout = "${xkb.layout}", variant = "${xkb.variant}", options = "${
        lib.optionalString (xkb.options != null) xkb.options
      }" }
      local colors = { accent = "rgb(${c.accent})", inactive = "rgb(${c.line})" }

    ''
    + builtins.readFile ./hyprland.lua;
  };

  home.packages = with pkgs; [
    screenshot
    wl-clipboard
    brightnessctl
    pwvucontrol
  ];

  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 26;
      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "clock" ];
      modules-right = [
        "tray"
        "pulseaudio"
        "network"
        "bluetooth"
        "battery"
      ];
      clock = {
        format = "{:%a %d %b  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
      };
      tray.spacing = 8;
      pulseaudio = {
        format = "vol {volume}%";
        format-muted = "vol muted";
        on-click = "pwvucontrol";
      };
      network = {
        format-wifi = "{essid} {signalStrength}%";
        format-ethernet = "wired";
        format-disconnected = "offline";
        tooltip-format = "{ifname} {ipaddr}";
        on-click = "ghostty -e nmtui";
      };
      bluetooth = {
        format = "bt";
        format-off = "bt off";
        format-disabled = "";
        format-connected = "bt {device_alias}";
        on-click = "ghostty -e bluetoothctl";
      };
      battery = {
        format = "bat {capacity}%";
        format-charging = "chg {capacity}%";
        states = {
          warning = 20;
          critical = 10;
        };
      };
    };
    style = ''
      * {
        font-family: "${font}";
        font-size: 12px;
        min-height: 0;
      }
      window#waybar {
        background: #${c.bgDark};
        color: #${c.fg};
      }
      #workspaces button {
        padding: 0 6px;
        color: #${c.muted};
        border-radius: 0;
      }
      #workspaces button.active {
        color: #${c.fg};
        box-shadow: inset 0 -2px #${c.accent};
      }
      #clock, #tray, #pulseaudio, #network, #bluetooth, #battery {
        padding: 0 10px;
      }
      #battery.warning, #battery.critical, #pulseaudio.muted, #network.disconnected {
        color: #${c.red};
      }
    '';
  };

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "${font}:size=11";
        terminal = "ghostty -e";
        launch-prefix = "uwsm app --";
        width = 40;
        lines = 12;
      };
      colors = {
        background = "${c.bg}ff";
        text = "${c.fg}ff";
        prompt = "${c.muted}ff";
        input = "${c.fg}ff";
        match = "${c.accent}ff";
        selection = "${c.line}ff";
        selection-text = "${c.fg}ff";
        selection-match = "${c.accent}ff";
        border = "${c.accent}ff";
      };
      border = {
        width = 2;
        radius = 6;
      };
    };
  };

  services.mako = {
    enable = true;
    settings = {
      font = "${font} 10";
      background-color = "#${c.bg}";
      text-color = "#${c.fg}";
      border-color = "#${c.line}";
      border-radius = 6;
      border-size = 2;
      width = 360;
      default-timeout = 5000;
    };
  };

  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [
        {
          monitor = "";
          color = "rgb(${c.bgDark})";
        }
      ];
      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = font;
          font_size = 64;
          color = "rgb(${c.fg})";
          position = "0, 120";
          halign = "center";
          valign = "center";
        }
      ];
      input-field = [
        {
          monitor = "";
          size = "300, 48";
          rounding = 6;
          outline_thickness = 2;
          outer_color = "rgb(${c.line})";
          inner_color = "rgb(${c.bg})";
          font_color = "rgb(${c.fg})";
          check_color = "rgb(${c.accent})";
          fail_color = "rgb(${c.red})";
          placeholder_text = "Password";
          fade_on_empty = false;
          position = "0, 0";
          halign = "center";
          valign = "center";
        }
      ];
    };
  };

  # Lock after 5 min, screen off after 5.5 min, suspend after 15 min.
  services.hypridle = {
    enable = true;
    settings = {
      general = {
        lock_cmd = "pidof hyprlock || hyprlock";
        before_sleep_cmd = "loginctl lock-session";
        after_sleep_cmd = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
      };
      listener = [
        {
          timeout = 300;
          on-timeout = "loginctl lock-session";
        }
        {
          timeout = 330;
          on-timeout = "hyprctl dispatch 'hl.dsp.dpms({ action = \"off\" })'";
          on-resume = "hyprctl dispatch 'hl.dsp.dpms({ action = \"on\" })'";
        }
        {
          timeout = 900;
          on-timeout = "systemctl suspend";
        }
      ];
    };
  };

  services.hyprpaper = {
    enable = true;
    settings = {
      splash = false;
      wallpaper = [
        {
          monitor = "";
          path = "${wallpaper}";
        }
      ];
    };
  };

  services.hyprpolkitagent.enable = true;

  gtk = {
    enable = true;
    gtk2.enable = false;
    # GTK 3 has no built-in theme named Adwaita-dark; this package ships it.
    theme = {
      name = "Adwaita-dark";
      package = pkgs.gnome-themes-extra;
    };
    iconTheme = {
      name = "Adwaita";
      package = pkgs.adwaita-icon-theme;
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Adwaita";
    package = pkgs.adwaita-icon-theme;
    size = 24;
    gtk.enable = true;
  };

  xdg.mimeApps.defaultApplications."inode/directory" = "thunar.desktop";
}
