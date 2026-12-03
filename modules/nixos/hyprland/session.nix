# Hyprland user session (Home Manager): compositor config, menu bar, dock,
# launcher, notifications, lock, idle, night light, wallpaper and GTK
# appearance. The look follows macOS: translucent glass on the bar, dock,
# launcher and notifications, one interface font (Inter), soft shadows and
# spring animations (hyprland.lua).
{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  c = import ./palette.nix;
  font = "Inter";
  wallpaper = import ./wallpaper.nix {
    inherit pkgs;
    palette = c;
  };
  xkb = osConfig.services.xserver.xkb;

  # bibata-cursors ships twelve variants (320 MB); keep the one in use: black
  # with a white outline, like the Mac pointer.
  cursor = pkgs.runCommand "bibata-modern-classic" { } ''
    mkdir -p $out/share/icons
    cp -r ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Classic $out/share/icons/
  '';

  # Big Sur-style icons. They fall back to KDE's Breeze, which is not
  # installed; fall back to Adwaita (installed below) instead.
  icons = pkgs.whitesur-icon-theme.overrideAttrs (old: {
    postInstall = (old.postInstall or "") + ''
      sed -i 's/^Inherits=.*/Inherits=Adwaita,hicolor/' $out/share/icons/*/index.theme
    '';
  });

  # nixpkgs' cliphist also installs example pickers for wofi, rofi and fzf,
  # which pull wofi into the system; only the cliphist binary is used here.
  cliphist = pkgs.cliphist.overrideAttrs {
    postPatch = "";
    postInstall = "";
  };

  # Wi-Fi, Bluetooth and "About" open in a small floating terminal (window rule
  # "float-tools" in hyprland.lua).
  floating = cmd: "uwsm app -- ghostty --class=tui.float --gtk-single-instance=false -e ${cmd}";

  # Small scripts for things no package does on its own. Bound to keys in
  # hyprland.lua and clickable in Waybar.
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
        region) grim -g "$(slurp -b '#${c.bg0}99' -c '#${c.accent}ff' -w 2)" "$file" ;;
        screen) grim "$file" ;;
        *) echo "usage: screenshot [region|screen]" >&2; exit 2 ;;
      esac
      wl-copy --type image/png < "$file"
      notify-send --app-name=screenshot --icon="$file" "Screenshot saved" "$file"
    '';
  };

  # Volume and brightness keys: change the level, then show it as a Mako
  # notification with a progress bar that replaces the previous one. No
  # separate OSD daemon.
  osd = pkgs.writeShellApplication {
    name = "osd";
    runtimeInputs = with pkgs; [
      wireplumber
      brightnessctl
      libnotify
      gawk
    ];
    text = ''
      sink=@DEFAULT_AUDIO_SINK@
      source=@DEFAULT_AUDIO_SOURCE@
      case "''${1:-}" in
        volume-up) wpctl set-mute "$sink" 0; wpctl set-volume -l 1 "$sink" 5%+ ;;
        volume-down) wpctl set-volume "$sink" 5%- ;;
        volume-mute) wpctl set-mute "$sink" toggle ;;
        mic-mute) wpctl set-mute "$source" toggle ;;
        brightness-up) brightnessctl -q -e4 -n2 set 5%+ ;;
        brightness-down) brightnessctl -q -e4 -n2 set 5%- ;;
        *) echo "usage: osd volume-up|volume-down|volume-mute|mic-mute|brightness-up|brightness-down" >&2; exit 2 ;;
      esac

      value=""
      case "$1" in
        volume-*)
          state=$(wpctl get-volume "$sink")
          value=$(awk '{ printf "%d", $2 * 100 }' <<< "$state")
          if [[ $state == *MUTED* ]]; then title="󰖁  Muted"; else title="󰕾  Volume"; fi
          ;;
        mic-*)
          if [[ $(wpctl get-volume "$source") == *MUTED* ]]; then title="󰍭  Microphone off"; else title="󰍬  Microphone on"; fi
          ;;
        brightness-*)
          value=$(( $(brightnessctl get) * 100 / $(brightnessctl max) ))
          title="󰃟  Brightness"
          ;;
      esac

      id_file="''${XDG_RUNTIME_DIR:-/tmp}/osd.id"
      id=$(cat "$id_file" 2> /dev/null || echo 0)
      args=(--app-name=osd --print-id --replace-id="$id" --expire-time=1200)
      [[ -n $value ]] && args+=(--hint="int:value:$value")
      notify-send "''${args[@]}" "$title" "''${value:+$value%}" > "$id_file"
    '';
  };

  powermenu = pkgs.writeShellApplication {
    name = "powermenu";
    runtimeInputs = [ pkgs.fuzzel ];
    text = ''
      choice=$(printf '%s\n' \
        "  About this computer" "󰌾  Lock" "󰒲  Suspend" "󰍃  Log out" \
        "󰜉  Reboot" "󰐥  Shut down" \
        | fuzzel --dmenu --prompt "" --lines 6 --width 24) || exit 0
      case "$choice" in
        *About*) ${floating "sh -c 'fastfetch; read -rsn1'"} ;;
        *Lock) loginctl lock-session ;;
        *Suspend) systemctl suspend ;;
        *"Log out") uwsm stop ;;
        *Reboot) systemctl reboot ;;
        *"Shut down") systemctl poweroff ;;
      esac
    '';
  };

  clipboard = pkgs.writeShellApplication {
    name = "clipboard";
    runtimeInputs = [
      cliphist
      pkgs.fuzzel
      pkgs.wl-clipboard
    ];
    text = ''
      cliphist list | fuzzel --dmenu --prompt "󰅌  " --with-nth 2 | cliphist decode | wl-copy
    '';
  };

  # nmtui's colours (newt), in the terminal's ANSI palette instead of its
  # default blue and grey.
  newtColors = lib.concatStringsSep ";" [
    "root=white,black"
    "window=lightgray,black"
    "border=blue,black"
    "title=blue,black"
    "textbox=lightgray,black"
    "label=lightgray,black"
    "button=black,blue"
    "actbutton=black,cyan"
    "compactbutton=lightgray,black"
    "listbox=lightgray,black"
    "actlistbox=black,blue"
    "sellistbox=blue,black"
    "actsellistbox=black,blue"
    "entry=white,black"
    "disentry=gray,black"
    "checkbox=lightgray,black"
    "actcheckbox=black,blue"
    "emptyscale=,black"
    "fullscale=,blue"
    "helpline=gray,black"
    "roottext=gray,black"
  ];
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

    ''
    + builtins.readFile ./hyprland.lua;
  };

  home.packages = with pkgs; [
    screenshot
    osd
    powermenu
    clipboard
    wl-clipboard
    brightnessctl
    pwvucontrol
    bluetui
    # Symbolic icons GTK 4 and libadwaita apps expect; WhiteSur's fallback.
    adwaita-icon-theme
  ];

  # The menu bar: system menu and the focused app's name on the left,
  # workspaces in the middle, status and the clock on the right.
  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 28;
      spacing = 0;
      modules-left = [
        "custom/menu"
        "hyprland/window"
      ];
      modules-center = [ "hyprland/workspaces" ];
      modules-right = [
        "tray"
        "idle_inhibitor"
        "power-profiles-daemon"
        "bluetooth"
        "network"
        "pulseaudio"
        "battery"
        "clock"
      ];

      "custom/menu" = {
        format = "";
        tooltip = false;
        on-click = "powermenu";
      };
      "hyprland/window" = {
        format = "{class}";
        separate-outputs = true;
        # App IDs to the names people know them by.
        rewrite = {
          "com\\.mitchellh\\.ghostty" = "Ghostty";
          "firefox" = "Firefox";
          "dev\\.zed\\.Zed" = "Zed";
          "com\\.anthropic\\.Claude" = "Claude";
          "thunar" = "Files";
          "tui\\.float" = "Settings";
          "com\\.saivert\\.pwvucontrol" = "Sound";
        };
      };
      "hyprland/workspaces" = {
        format = "{icon}";
        format-icons = {
          active = "●";
          default = "●";
          empty = "○";
        };
        persistent-workspaces."*" = 5;
      };
      clock = {
        format = "{:%a %d %b  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
        calendar = {
          mode = "month";
          format.today = "<span color='#${c.accent}'><b>{}</b></span>";
        };
      };
      tray = {
        icon-size = 15;
        spacing = 10;
      };
      idle_inhibitor = {
        format = "{icon}";
        format-icons = {
          activated = "󰅶";
          deactivated = "󰛊";
        };
        tooltip-format-activated = "Staying awake";
        tooltip-format-deactivated = "Screen locks when idle";
      };
      power-profiles-daemon = {
        format = "{icon}";
        tooltip-format = "Power profile: {profile} (click to change)";
        format-icons = {
          performance = "󰓅";
          balanced = "󰗑";
          power-saver = "󰌪";
        };
      };
      network = {
        format-wifi = "{icon}";
        format-ethernet = "󰈀";
        format-disconnected = "󰤮";
        format-icons = [
          "󰤟"
          "󰤢"
          "󰤥"
          "󰤨"
        ];
        tooltip-format-wifi = "{essid}  {signalStrength}%\n{ipaddr}";
        tooltip-format-ethernet = "{ifname}\n{ipaddr}";
        tooltip-format-disconnected = "Offline";
        on-click = floating "env NEWT_COLORS='${newtColors}' nmtui";
      };
      bluetooth = {
        format = "󰂯";
        format-off = "󰂲";
        format-disabled = "";
        format-connected = "󰂱";
        tooltip-format = "Bluetooth {status}";
        tooltip-format-connected = "{device_enumerate}";
        tooltip-format-enumerate-connected = "{device_alias}";
        on-click = floating "bluetui";
      };
      pulseaudio = {
        format = "{icon}";
        format-muted = "󰖁";
        format-icons.default = [
          "󰕿"
          "󰖀"
          "󰕾"
        ];
        tooltip-format = "{desc}  {volume}%";
        on-click = "uwsm app -- pwvucontrol";
        on-click-right = "osd volume-mute";
      };
      battery = {
        format = "{capacity}%  {icon}";
        format-charging = "{capacity}%  󰂄";
        format-icons = [
          "󰁺"
          "󰁻"
          "󰁼"
          "󰁽"
          "󰁾"
          "󰁿"
          "󰂀"
          "󰂁"
          "󰂂"
          "󰁹"
        ];
        tooltip-format = "{timeTo}\n{power:.1f} W";
        states = {
          warning = 25;
          critical = 10;
        };
      };
    };
    # Translucent over the blurred wallpaper (layer rule "glass" in
    # hyprland.lua), white text, no boxes: the bar recedes like a Mac's.
    style = ''
      * {
        font-family: "${font}", "Symbols Nerd Font Mono";
        font-size: 13px;
        font-weight: 500;
        min-height: 0;
        border: none;
        border-radius: 0;
      }
      window#waybar {
        background: alpha(#${c.bg}, 0.45);
        color: #${c.fg};
      }
      tooltip {
        background: alpha(#${c.bg2}, 0.96);
        border: 1px solid alpha(#ffffff, 0.12);
        border-radius: 10px;
      }
      tooltip label {
        color: #${c.fg};
      }
      #custom-menu {
        font-size: 15px;
        padding: 0 10px 0 16px;
      }
      #window {
        font-weight: 700;
        padding: 0 8px;
      }
      #workspaces button {
        padding: 0 5px;
        color: alpha(#${c.fg}, 0.35);
        background: transparent;
        box-shadow: none;
        text-shadow: none;
        font-size: 9px;
      }
      #workspaces button.active {
        color: #${c.fg};
      }
      #workspaces button.urgent {
        color: #${c.orange};
      }
      #workspaces button:hover {
        color: alpha(#${c.fg}, 0.7);
        background: transparent;
      }
      #tray, #idle_inhibitor, #power-profiles-daemon, #bluetooth, #network,
      #pulseaudio, #battery, #clock {
        padding: 0 8px;
      }
      #clock {
        padding-right: 16px;
      }
      #idle_inhibitor.activated, #power-profiles-daemon.performance {
        color: #${c.orange};
      }
      #battery.charging {
        color: #${c.green};
      }
      #battery.warning:not(.charging) {
        color: #${c.yellow};
      }
      #battery.critical:not(.charging) {
        color: #${c.red};
      }
      #pulseaudio.muted, #network.disconnected, #bluetooth.off {
        color: alpha(#${c.fg}, 0.4);
      }
    '';
  };

  # A Mac-style dock that slides up when the pointer touches the bottom edge
  # and hides again, so it takes no screen space: pinned apps, then running
  # ones, each with a dot while open. Event-driven (Hyprland's socket), so it
  # does no work while nothing happens. It launches apps as its own child
  # processes, so KillMode=process keeps them alive when the dock restarts
  # (for instance after a switch).
  systemd.user.services.dock = {
    Unit = {
      Description = "Dock";
      PartOf = [ "graphical-session.target" ];
      After = [ "graphical-session.target" ];
    };
    Service = {
      ExecStart = lib.concatStringsSep " " [
        (lib.getExe pkgs.nwg-dock-hyprland)
        "-d" # hide until the pointer reaches the hotspot
        "-l top -hl top" # below fullscreen windows, so videos stay clean
        "-i 40 -mb 6"
        "-c fuzzel -ico view-app-grid-symbolic -lp end"
        "-g tui.float"
      ];
      Restart = "on-failure";
      KillMode = "process";
    };
    Install.WantedBy = [ "graphical-session.target" ];
  };
  xdg.configFile."nwg-dock-hyprland/style.css".text = ''
    window {
      background: alpha(#${c.bg2}, 0.55);
      border: 1px solid alpha(#ffffff, 0.12);
      border-radius: 20px;
    }
    #box {
      padding: 6px 8px 2px 8px;
    }
    button, image {
      background: none;
      border: none;
      box-shadow: none;
    }
    button {
      padding: 2px 4px;
      margin: 0 1px;
      border-radius: 12px;
      color: #${c.fg};
    }
    button:hover {
      background: alpha(#ffffff, 0.12);
    }
    #active {
      border-bottom: none;
    }
  '';
  # Pinned apps. The dock rewrites this file when you pin or unpin from its
  # menu, so it is written once if missing instead of managed (a managed file
  # would be read-only).
  home.activation.dockPins = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    pins="${config.xdg.cacheHome}/nwg-dock-pinned"
    if [ ! -e "$pins" ]; then
      run mkdir -p "$(dirname "$pins")"
      run printf '%s\n' firefox com.mitchellh.ghostty dev.zed.Zed com.anthropic.Claude thunar > "$pins"
    fi
  '';

  # Spotlight: a wide, centred search field over frosted glass. Also the
  # look of the clipboard history and the power menu.
  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "${font}:size=14";
        icon-theme = "WhiteSur-dark";
        prompt = "\"󰍉  \"";
        placeholder = "Search";
        terminal = "ghostty -e";
        launch-prefix = "uwsm app --";
        width = 44;
        lines = 8;
        horizontal-pad = 16;
        vertical-pad = 14;
        inner-pad = 10;
        line-height = 30;
        image-size-ratio = 0;
      };
      colors = {
        background = "${c.bg}c8";
        text = "${c.fg}ff";
        prompt = "${c.muted}ff";
        placeholder = "${c.muted}ff";
        input = "${c.fg}ff";
        match = "${c.fg}ff";
        selection = "${c.accent}ff";
        selection-text = "ffffffff";
        selection-match = "ffffffff";
        border = "ffffff24";
      };
      border = {
        width = 1;
        radius = 16;
        selection-radius = 8;
      };
    };
  };

  services.mako = {
    enable = true;
    settings = {
      font = "${font} 10.5";
      background-color = "#${c.bg2}d0";
      text-color = "#${c.fg}";
      border-color = "#ffffff24";
      progress-color = "over #${c.bg4}";
      border-radius = 16;
      border-size = 1;
      padding = "12,14";
      margin = "12";
      width = 360;
      icons = true;
      max-icon-size = 40;
      default-timeout = 5000;
      "urgency=critical" = {
        border-color = "#${c.red}";
        default-timeout = 0;
      };
      # Volume and brightness levels from `osd`: a pill near the bottom.
      "app-name=osd" = {
        anchor = "bottom-center";
        outer-margin = "0,0,80,0";
        width = 280;
        border-radius = 22;
        format = "<b>%s</b>  %b";
        progress-color = "over #${c.accent}55";
        default-timeout = 1200;
        history = 0;
      };
    };
  };

  # Clipboard history behind Super+V (`clipboard`).
  services.cliphist = {
    enable = true;
    package = cliphist;
    extraOptions = [
      "-max-items"
      "200"
    ];
  };

  # Lock screen in the Mac layout: the date above a large clock, the user
  # and a pill-shaped password field below, over the blurred wallpaper. The
  # blur is computed once when the screen locks.
  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [
        {
          monitor = "";
          path = "${wallpaper}";
          color = "rgb(${c.bg0})";
          blur_passes = 3;
          blur_size = 10;
          brightness = 0.7;
        }
      ];
      label = [
        {
          monitor = "";
          text = "cmd[update:60000] date +'%A %-d %B'";
          font_family = "${font} SemiBold";
          font_size = 20;
          color = "rgba(${c.fg}e6)";
          position = "0, -120";
          halign = "center";
          valign = "top";
        }
        {
          monitor = "";
          text = "$TIME";
          font_family = "${font} Bold";
          font_size = 104;
          color = "rgba(${c.fg}e6)";
          position = "0, -150";
          halign = "center";
          valign = "top";
        }
        {
          monitor = "";
          text = "$USER";
          font_family = "${font} SemiBold";
          font_size = 14;
          color = "rgb(${c.fg})";
          position = "0, 150";
          halign = "center";
          valign = "bottom";
        }
      ];
      input-field = [
        {
          monitor = "";
          size = "240, 38";
          rounding = -1;
          outline_thickness = 0;
          dots_size = 0.22;
          dots_spacing = 0.35;
          inner_color = "rgba(ffffff26)";
          font_color = "rgb(${c.fg})";
          font_family = font;
          check_color = "rgba(${c.accent}aa)";
          fail_color = "rgba(${c.red}aa)";
          capslock_color = "rgba(${c.yellow}aa)";
          placeholder_text = "<span foreground='##ffffffaa'>Enter Password</span>";
          fail_text = "$FAIL";
          fade_on_empty = false;
          position = "0, 90";
          halign = "center";
          valign = "bottom";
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

  # Warmer screen from 20:00 to 07:00 (local time, see time.timeZone).
  services.hyprsunset = {
    enable = true;
    settings.profile = [
      {
        time = "7:00";
        identity = true;
      }
      {
        time = "20:00";
        temperature = 4500;
      }
    ];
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

  # adw-gtk3 makes GTK 3 apps (Thunar) look like libadwaita ones, so every
  # app shares one style; WhiteSur gives them Big Sur-style icons.
  gtk = {
    enable = true;
    gtk2.enable = false;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "WhiteSur-dark";
      package = icons;
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Classic";
    package = cursor;
    size = 24;
    gtk.enable = true;
  };

  xdg.mimeApps.defaultApplications."inode/directory" = "thunar.desktop";
}
