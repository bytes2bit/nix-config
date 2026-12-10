# Hyprland user session (Home Manager): compositor config, bar, launcher,
# notifications, lock, idle, night light, wallpaper and GTK appearance.
{
  lib,
  osConfig,
  pkgs,
  ...
}:
let
  c = import ./palette.nix;
  font = "JetBrains Mono";
  # One text size for the bar, launcher and notifications, matching Ghostty
  # (../../home/ghostty.nix) and the GTK fonts (./default.nix).
  fontSize = 11;
  wallpaper = import ./wallpaper.nix {
    inherit pkgs;
    palette = c;
  };
  xkb = osConfig.services.xserver.xkb;

  # bibata-cursors ships twelve variants (320 MB); keep the one in use.
  cursor = pkgs.runCommand "bibata-modern-ice" { } ''
    mkdir -p $out/share/icons
    cp -r ${pkgs.bibata-cursors}/share/icons/Bibata-Modern-Ice $out/share/icons/
  '';

  # nixpkgs' cliphist also installs example pickers for wofi, rofi and fzf,
  # which pull wofi into the system; only the cliphist binary is used here.
  cliphist = pkgs.cliphist.overrideAttrs {
    postPatch = "";
    postInstall = "";
  };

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
        "󰌾  Lock" "󰒲  Suspend" "󰍃  Log out" \
        "󰜉  Reboot" "󰐥  Shut down" \
        | fuzzel --dmenu --prompt "" --lines 5 --width 18) || exit 0
      case "$choice" in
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

  # Wi-Fi and Bluetooth TUIs open in a small floating terminal (window rule
  # "float-tools" in hyprland.lua matches the title). The window belongs to
  # the resident Ghostty service, which gives each one its own scope, so
  # there is nothing for UWSM to wrap.
  floating = cmd: "ghostty +new-window --title=tui.float -e ${cmd}";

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
      local colors = { accent = "rgb(${c.accent})", inactive = "rgb(${c.bg3})" }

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
    # Symbolic icons GTK 4 and libadwaita apps expect; Papirus' fallback.
    adwaita-icon-theme
  ];

  programs.waybar = {
    enable = true;
    systemd.enable = true;
    settings.main = {
      layer = "top";
      position = "top";
      height = 32;
      spacing = 0;
      modules-left = [ "hyprland/workspaces" ];
      modules-center = [ "clock" ];
      modules-right = [
        "tray"
        "idle_inhibitor"
        "power-profiles-daemon"
        "network"
        "bluetooth"
        "pulseaudio"
        "battery"
        "custom/power"
      ];

      "hyprland/workspaces" = {
        format = "{id}";
        persistent-workspaces."*" = 5;
      };
      clock = {
        format = "{:%a %d %b  %H:%M}";
        tooltip-format = "<tt>{calendar}</tt>";
        calendar = {
          mode = "month";
          format = {
            months = "<span color='#${c.fg}'><b>{}</b></span>";
            weekdays = "<span color='#${c.muted}'>{}</span>";
            days = "<span color='#${c.fgDim}'>{}</span>";
            today = "<span color='#${c.accent}'><b><u>{}</u></b></span>";
          };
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
        # Soft-blocked (rfkill) stays visible: hiding it left no way back.
        # Without an adapter (late USB enumeration, the VM) a click could
        # only open bluetui to an error, so the icon waits for one.
        format-disabled = "󰂲";
        format-no-controller = "";
        format-connected = "󰂱";
        tooltip-format = "Bluetooth {status}";
        tooltip-format-connected = "{device_enumerate}";
        tooltip-format-enumerate-connected = "{device_alias}";
        # bluetui only prints an rfkill hint and exits when the adapter is
        # blocked, which closes its window at once. systemd-rfkill keeps the
        # unblocked state across reboots, and the seat user may write
        # /dev/rfkill, so no sudo.
        on-click = "rfkill unblock bluetooth; ${floating "bluetui"}";
      };
      pulseaudio = {
        format = "{icon}  {volume}%";
        format-muted = "󰖁";
        format-icons.default = [
          "󰕿"
          "󰖀"
          "󰕾"
        ];
        tooltip-format = "{desc}";
        on-click = "uwsm-app -- pwvucontrol";
        on-click-right = "osd volume-mute";
      };
      battery = {
        format = "{icon}  {capacity}%";
        format-charging = "󰂄  {capacity}%";
        format-plugged = "󰚥  {capacity}%";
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
      "custom/power" = {
        format = "󰐥";
        tooltip-format = "Power menu";
        on-click = "powermenu";
      };
    };
    # Three rounded segments (workspaces, clock, status) on the darkest
    # background, inset by Hyprland's outer gap so they line up with windows.
    # Colour only marks state: the active workspace, warnings, power.
    style = ''
      * {
        font-family: "${font}", "Symbols Nerd Font Mono";
        font-size: ${toString fontSize}pt;
        min-height: 0;
        border: none;
        border-radius: 0;
        box-shadow: none;
        text-shadow: none;
        transition: none;
      }
      window#waybar {
        background: #${c.bg0};
        color: #${c.fgDim};
      }
      tooltip {
        background: #${c.bg};
        border: 1px solid #${c.bg4};
        border-radius: 8px;
      }
      tooltip label {
        color: #${c.fg};
        padding: 2px 4px;
      }
      .modules-left, .modules-center, .modules-right {
        background: #${c.bg2};
        border: 1px solid #${c.bg3};
        border-radius: 8px;
        margin: 4px 0;
        padding: 0 3px;
      }
      .modules-left {
        margin-left: 8px;
      }
      .modules-right {
        margin-right: 8px;
      }

      #workspaces button {
        padding: 0 8px;
        margin: 3px 1px;
        color: #${c.fgDim};
        background: transparent;
        border-radius: 6px;
      }
      #workspaces button.empty {
        color: #${c.bg5};
      }
      #workspaces button:hover {
        background: #${c.bg3};
        color: #${c.fg};
      }
      #workspaces button.active {
        background: #${c.accent};
        color: #${c.bg0};
        font-weight: bold;
      }
      #workspaces button.urgent {
        background: #${c.red};
        color: #${c.bg0};
      }

      #clock {
        color: #${c.fg};
        font-weight: bold;
        padding: 0 10px;
      }

      #tray, #idle_inhibitor, #power-profiles-daemon, #network, #bluetooth,
      #pulseaudio, #battery, #custom-power {
        padding: 0 8px;
        margin: 3px 0;
        border-radius: 6px;
      }
      #idle_inhibitor:hover, #power-profiles-daemon:hover, #network:hover,
      #bluetooth:hover, #pulseaudio:hover, #custom-power:hover {
        background: #${c.bg3};
        color: #${c.fg};
      }
      #idle_inhibitor.activated, #power-profiles-daemon.performance {
        color: #${c.yellow};
      }
      #power-profiles-daemon.power-saver, #battery.charging, #battery.plugged {
        color: #${c.green};
      }
      #battery.warning:not(.charging) {
        color: #${c.yellow};
      }
      #battery.critical:not(.charging) {
        background: #${c.red};
        color: #${c.bg0};
      }
      #pulseaudio.muted, #network.disconnected, #bluetooth.off,
      #bluetooth.disabled {
        color: #${c.bg5};
      }
      #custom-power {
        color: #${c.red};
        margin-left: 3px;
      }
    '';
  };

  programs.fuzzel = {
    enable = true;
    settings = {
      main = {
        font = "${font}:size=${toString fontSize}";
        icon-theme = "Papirus-Dark";
        prompt = "\"❯ \"";
        terminal = "ghostty +new-window -e";
        launch-prefix = "uwsm-app --";
        width = 38;
        lines = 10;
        horizontal-pad = 16;
        vertical-pad = 12;
        inner-pad = 8;
        line-height = 22;
      };
      colors = {
        background = "${c.bg}ff";
        text = "${c.fgDim}ff";
        prompt = "${c.accent}ff";
        placeholder = "${c.muted}ff";
        input = "${c.fg}ff";
        match = "${c.yellow}ff";
        selection = "${c.bg3}ff";
        selection-text = "${c.fg}ff";
        selection-match = "${c.yellow}ff";
        border = "${c.bg4}ff";
      };
      border = {
        width = 2;
        radius = 10;
      };
    };
  };

  services.mako = {
    enable = true;
    settings = {
      font = "${font} ${toString fontSize}";
      background-color = "#${c.bg}";
      text-color = "#${c.fg}";
      border-color = "#${c.bg4}";
      progress-color = "over #${c.bg3}";
      border-radius = 10;
      border-size = 2;
      padding = "12,14";
      margin = "10";
      width = 360;
      icons = true;
      max-icon-size = 48;
      default-timeout = 5000;
      "urgency=critical" = {
        border-color = "#${c.red}";
        default-timeout = 0;
      };
      # Volume and brightness levels from `osd`: centred near the bottom.
      "app-name=osd" = {
        anchor = "bottom-center";
        outer-margin = "0,0,80,0";
        width = 280;
        format = "<b>%s</b>  %b";
        border-color = "#${c.bg4}";
        progress-color = "over #${c.accent}38";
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

  programs.hyprlock = {
    enable = true;
    settings = {
      general.hide_cursor = true;
      background = [
        {
          monitor = "";
          path = "${wallpaper}";
          color = "rgb(${c.bg0})";
        }
      ];
      label = [
        {
          monitor = "";
          text = "$TIME";
          font_family = "${font} ExtraBold";
          font_size = 96;
          color = "rgb(${c.fg})";
          position = "0, 220";
          halign = "center";
          valign = "center";
        }
        {
          monitor = "";
          text = "cmd[update:60000] date +'%A, %d %B'";
          font_family = font;
          font_size = 16;
          color = "rgb(${c.fgDim})";
          position = "0, 130";
          halign = "center";
          valign = "center";
        }
      ];
      input-field = [
        {
          monitor = "";
          size = "320, 50";
          rounding = 10;
          outline_thickness = 2;
          dots_size = 0.25;
          dots_spacing = 0.4;
          outer_color = "rgb(${c.bg4})";
          inner_color = "rgb(${c.bg})";
          font_color = "rgb(${c.fg})";
          font_family = font;
          check_color = "rgb(${c.accent})";
          fail_color = "rgb(${c.red})";
          capslock_color = "rgb(${c.yellow})";
          placeholder_text = "<span foreground='##${c.muted}'>Password</span>";
          fail_text = "$FAIL";
          fade_on_empty = false;
          position = "0, -20";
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

  # adw-gtk3 makes GTK 3 apps (Thunar) look like libadwaita ones; Papirus
  # covers the icons GTK 3 apps ask for that Adwaita no longer ships.
  gtk = {
    enable = true;
    gtk2.enable = false;
    theme = {
      name = "adw-gtk3-dark";
      package = pkgs.adw-gtk3;
    };
    iconTheme = {
      name = "Papirus-Dark";
      # Papirus falls back to KDE's Breeze icons, which bring Qt and its
      # database drivers (hundreds of MB). Fall back to Adwaita instead.
      package = (pkgs.papirus-icon-theme.override { color = "bluegrey"; }).overrideAttrs {
        propagatedBuildInputs = [ pkgs.hicolor-icon-theme ];
        postInstall = "sed -i 's/^Inherits=.*/Inherits=Adwaita,hicolor/' $out/share/icons/*/index.theme";
      };
    };
  };

  home.pointerCursor = {
    enable = true;
    name = "Bibata-Modern-Ice";
    package = cursor;
    size = 24;
    gtk.enable = true;
  };

  # gtk and pointerCursor would also write their theme to dconf, which the
  # system database (default.nix) already sets. Home Manager writes it at
  # boot through a throwaway D-Bus session; that starts gvfs, which mounts
  # ~/.gvfs and crashes, and the dead mount breaks listing ~ in Thunar.
  dconf.enable = false;

  xdg.mimeApps.defaultApplications."inode/directory" = "thunar.desktop";
}
