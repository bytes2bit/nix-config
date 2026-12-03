# nix-config

A minimal, reproducible NixOS developer workstation, as a single flake.
Forked from [AlexNabokikh/nix-config](https://github.com/AlexNabokikh/nix-config)
(MIT) and reduced to one opinionated setup: Hyprland, Zed, Firefox, Ghostty,
Claude Desktop and Codex CLI.

Every installed package serves a stated requirement. If you need something
else, add it when you need it, or run it once with `, <command>`.

This branch (`mac`) is an experiment: the desktop takes after macOS. A
translucent menu bar with the app's name, a dock that slides up from the bottom
edge, a Spotlight-style launcher on Super+Space, notifications and lock screen
in the Mac layout, Inter as the interface font, continuous (squircle) window
corners with soft shadows, and spring animations that keep their momentum when
interrupted. Colours are the macOS dark system colours
(`modules/nixos/hyprland/palette.nix`), used by Hyprland, Waybar, the dock,
Fuzzel, Mako, Hyprlock, the console and a wallpaper generated at build time;
Ghostty ("Apple System Colors") and Zed ("macOS Classic Dark") match.

The feel is bought where it is cheap: windows stay opaque, and only the bar,
dock, launcher and notifications are frosted, blurring the cached wallpaper
(`xray`) instead of live content. Shadows and animations draw only when
something changes; nothing animates while idle. The rest is unchanged:
hardware video decoding, compressed RAM swap, low-priority Nix builds.

## What you get

| Area | Choice |
| --- | --- |
| Base | NixOS unstable (pinned in `flake.lock`), Home Manager, systemd-boot (3 s timeout, 10 generations), NetworkManager, firewall, PipeWire + WirePlumber, Bluetooth, power-profiles-daemon, UPower, fwupd, zram swap, systemd-oomd, sudo with password |
| Desktop | Hyprland (via UWSM, greetd + tuigreet login), Waybar (menu bar), nwg-dock-hyprland (dock), Fuzzel, Mako (also the volume/brightness display), Hyprlock, Hypridle, Hyprpaper, hyprsunset (night light), cliphist (clipboard history), Thunar, GNOME Keyring, GTK/Hyprland portals |
| Look | macOS-style dark, adw-gtk3, WhiteSur icons, Bibata Classic cursor, Inter + JetBrains Mono + Noto (all scripts, emoji) + Nerd Font symbols |
| Apps | Ghostty (terminal), Firefox (browser, with uBlock Origin), Zed (editor), nano (fallback editor), Claude Desktop, Codex CLI |
| Shell | Zsh (autosuggestions, syntax highlighting), Starship, fzf, zoxide, eza, bat, direnv + nix-direnv, nix-index + comma |
| Utilities | git, gh, lazygit, delta, curl, wget, ripgrep, fd, jq, zip, unzip, btop, fastfetch, powertop, bluetui, nh |
| Measuring | hyperfine, perf, strace |
| C/C++ | gcc, clang, clangd, gdb, cmake, make, ninja, pkg-config |
| Rust | rustc, cargo, rustfmt, clippy, rust-analyzer (nixpkgs, no rustup) |
| Go | go, gopls |
| JS/TS | bun (no global Node.js, npm, Yarn or pnpm) |
| Python | python3, uv |
| Nix | nixd, nixfmt |

Not included on purpose: other desktops, editors, browsers or AI agents,
containers, VMs, databases, cloud CLIs, local LLMs, games, office suites.

## Layout

```text
flake.nix                  inputs, hosts, checks, formatter
hosts/
  vm/                      QEMU host for CI, tests and `make vm`
  <laptop>/                one directory per laptop (default.nix + hardware.nix)
modules/
  nixos/base.nix           system baseline imported by every host
  nixos/claude-desktop.nix Claude Desktop + nix-ld
  nixos/hyprland/          desktop: system side, user session, hyprland.lua,
                           palette.nix (colours), wallpaper.nix (generated)
  home/                    Home Manager: shell, git, utilities, toolchains, apps
  home/ai/                 Claude Code + Codex settings and shared AGENTS.md
pkgs/claude-desktop/       package of Anthropic's official .deb + update script
tests/vm.nix               VM smoke test
docs/secrets.md            sops-nix + age
```

[AGENTS.md](AGENTS.md) explains the conventions.

## Install on a new laptop

Requirements: x86_64, UEFI, the [NixOS installer ISO](https://nixos.org/download/)
on a USB stick, Secure Boot disabled.

1. Boot the installer and connect to the network (Ethernet works
   automatically; for Wi-Fi see the
   [manual](https://nixos.org/manual/nixos/unstable/#sec-installation-manual-networking)).
2. Partition, format and mount the disk under `/mnt` with an EFI partition at
   `/mnt/boot`, following the
   [manual](https://nixos.org/manual/nixos/unstable/#sec-installation-manual-partitioning).
   Example for a whole NVMe disk (destroys its contents):

   ```sh
   sudo -i
   parted /dev/nvme0n1 -- mklabel gpt
   parted /dev/nvme0n1 -- mkpart ESP fat32 1MB 1GB
   parted /dev/nvme0n1 -- set 1 esp on
   parted /dev/nvme0n1 -- mkpart root ext4 1GB 100%
   mkfs.fat -F 32 -n boot /dev/nvme0n1p1
   mkfs.ext4 -L nixos /dev/nvme0n1p2
   mount /dev/disk/by-label/nixos /mnt
   mount --mkdir -o umask=077 /dev/disk/by-label/boot /mnt/boot
   ```

3. Generate the hardware configuration and fetch this repository:

   ```sh
   nixos-generate-config --root /mnt
   nix-shell -p git
   git clone https://github.com/bytes2bit/nix-config /mnt/etc/nix-config
   cd /mnt/etc/nix-config
   ```

4. Add the host as described in [Add a laptop](#add-a-laptop), then `git add`
   it (flakes only see tracked files).
5. Install, set the user's password, move the repository into their home, reboot:

   ```sh
   nixos-install --flake .#laptop          # asks for a root password
   nixos-enter --root /mnt -c 'passwd alice'
   mv /mnt/etc/nix-config /mnt/home/alice/nix-config
   nixos-enter --root /mnt -c 'chown -R alice:users /home/alice/nix-config'
   reboot
   ```

6. Log in at the greeter, then follow [After the first login](#after-the-first-login).
   Commit the new host directory and push it.

## Add a laptop

1. `mkdir hosts/laptop` and copy the generated hardware file:
   `cp /mnt/etc/nixos/hardware-configuration.nix hosts/laptop/hardware.nix`
   (on an installed system: `nixos-generate-config --show-hardware-config > hosts/laptop/hardware.nix`).
   Never write this file by hand.
2. Create `hosts/laptop/default.nix`:

   ```nix
   {
     imports = [
       ./hardware.nix
       ../../modules/nixos/base.nix
     ];

     networking.hostName = "laptop";
     user.name = "alice";
     # Copy from the generated configuration.nix; never change it afterwards.
     system.stateVersion = "26.11";

     time.timeZone = "Europe/Berlin";
     i18n.defaultLocale = "en_US.UTF-8";
     services.xserver.xkb = {
       layout = "us";           # e.g. "us,de"
       variant = "";
       options = "";            # e.g. "grp:alt_shift_toggle,caps:escape"
     };

     home-manager.users.alice.programs.git.settings.user = {
       name = "Alice Example";
       email = "alice@example.com";
     };
   }
   ```

   The keyboard layout applies to Hyprland and the console.

3. Register it in `flake.nix` next to `vm`:

   ```nix
   laptop = inputs.nixpkgs.lib.nixosSystem {
     specialArgs = { inherit inputs; };
     modules = [ ./hosts/laptop ];
   };
   ```

4. GPU and hardware extras, in the host file:
   - **Intel/AMD graphics**: nothing to add (Mesa, Vulkan included). Intel
     laptops may add `services.thermald.enable = true;`.
   - **NVIDIA** (Turing or newer):

     ```nix
     services.xserver.videoDrivers = [ "nvidia" ];
     hardware.nvidia = {
       open = true;
       modesetting.enable = true;
     };
     nixpkgs.config.allowUnfreePredicate = lib.mkForce (pkg:
       builtins.elem (lib.getName pkg) [ "claude-desktop" "nvidia-x11" "nvidia-settings" ]);
     ```

     Hybrid Intel/AMD + NVIDIA laptops also need `hardware.nvidia.prime`
     (see the [NixOS wiki](https://wiki.nixos.org/wiki/NVIDIA)).
   - Model-specific quirks: check
     [nixos-hardware](https://github.com/NixOS/nixos-hardware) and copy only the
     options you need.
5. Optional secrets: [docs/secrets.md](docs/secrets.md).
6. `make build HOST=laptop` to check it builds before installing or applying.

## Daily use

Run from the repository root. `HOST` defaults to `hostname -s`.

| Command | Runs | Purpose |
| --- | --- | --- |
| `make build` | `nixos-rebuild build --flake .#$HOST` | Build without activating; result in `./result` |
| `make eval` | `nix flake check --no-build` | Evaluate all hosts and checks, run module assertions |
| `make test` | `nix build .#checks.x86_64-linux.vm-test` | Boot the VM, log into Hyprland, open every app, compile with every toolchain, decrypt test secrets |
| `make vm` | runs `.#nixosConfigurations.vm.config.system.build.vm` | Interactive VM (login `dev` / `dev`); disk state in `vm.qcow2` |
| `make apply` | `sudo nixos-rebuild switch --flake .#$HOST` | Build and activate now |
| `make boot` | `sudo nixos-rebuild boot --flake .#$HOST` | Activate on next boot |
| `make rollback` | `sudo nixos-rebuild switch --rollback` | Return to the previous generation (older ones: pick in the boot menu) |
| `make fmt` / `make fmt-check` | `nix fmt` (nixfmt via treefmt) | Format / check formatting |
| `make update` | `nix flake update` | Update nixpkgs, Home Manager, sops-nix, the nix-index database; then `make test` and commit `flake.lock` |
| `make update-claude` | `pkgs/claude-desktop/update.sh` | Pin Claude Desktop to Anthropic's newest signed release |

`nh os switch` (flake path preset to `~/nix-config`) is an alternative to
`make apply` that shows a package diff. Old generations are cleaned weekly
(keeping the last 10 and anything from the last 14 days).

## Keybindings

| Keys | Action |
| --- | --- |
| Super + Return | Ghostty |
| Super + Space | Launcher (Fuzzel, Spotlight-style) |
| Super + B / C / E / A | Firefox / Zed / Thunar / Claude Desktop |
| Super + V | Clipboard history |
| Super + N / Shift + N | Dismiss notifications / bring the last one back |
| Super + Q | Close window |
| Super + F / T | Fullscreen / toggle split |
| Super + Shift + Space | Toggle floating |
| Super + arrows or H J K L | Move focus (add Shift to move the window) |
| Super + 1-0 | Workspace 1-10 (add Shift to move the window) |
| Super + Tab | Previous workspace |
| Super + S / Shift + S | Show or hide the scratchpad / move the window there |
| Super + drag (left / right) | Move / resize window |
| Three-finger swipe | Next / previous workspace |
| Two-finger click | Right click |
| Print / Shift + Print | Screenshot region / screen to `~/Pictures/Screenshots` and the clipboard |
| Super + Escape or Ctrl + Q | Lock |
| Super + Shift + Escape | Power menu (about, lock, suspend, log out, reboot, shut down); also the NixOS logo in the menu bar |
| Volume, mute, brightness keys | Work, also on the lock screen, and show the level |

The screen locks after 5 minutes idle, turns off at 5.5 and the laptop
suspends at 15; a fullscreen window keeps it awake, and so does the coffee cup
in Waybar. From 20:00 to 07:00 (local time) the screen is warmer.

The menu bar, left to right: the system menu (power menu and "About this
computer"), the focused app, workspace dots, then tray, stay awake, power
profile (click to cycle), Bluetooth (`bluetui`), Wi-Fi (`nmtui`), volume (click
for the mixer, right-click to mute), battery and the clock.

The dock appears when the pointer touches the bottom edge, below the middle of
the screen, and hides a second after it leaves. Right-click an app to pin or
unpin it; the grid icon opens the launcher.

In the shell: `cd <part of a path>` jumps to the most used match (zoxide),
Ctrl+R searches history, Ctrl+T inserts a file, Alt+C changes directory (fzf),
`ls`/`ll`/`lt` list with Git status (eza), `lg` opens lazygit, `man` pages are
highlighted (bat). A command that is not installed shows which package has it;
`, <command>` runs it once without installing.

## After the first login

These steps hold credentials or accounts and are deliberately not declarative:

- **Wi-Fi**: click the network module in Waybar (`nmtui`).
- **GitHub**: `gh auth login` (also makes gh Git's credential helper).
- **Claude Desktop** (Super + A): sign in through the browser. The login is
  kept in GNOME Keyring, which is unlocked by your login password. On first use
  of the Code tab the app downloads Claude Code into `~/.config/Claude/`.
  The default permission mode for local Code sessions is set to `auto` in
  `~/.claude/settings.json`; Auto mode depends on your plan and model, and you
  can still switch modes per session in the app.
- **Codex**: `codex login`. It runs without approval prompts, writes inside
  the workspace and has network access. For full filesystem access:
  `codex --profile unrestricted`.
- **Firefox**: optionally sign in to sync. Profile data stays outside Nix.
- **Firmware**: `fwupdmgr refresh && fwupdmgr update`.

## AI agents

`modules/home/ai/AGENTS.md` is the shared instruction file, installed as
`~/.claude/CLAUDE.md` and `~/.codex/AGENTS.md`. Settings are merged into the
apps' own (writable) config files on every switch, so values declared in Nix win
and everything else the apps record survives. Credentials, conversation
history and caches stay in `~/.claude*`, `~/.config/Claude` and `~/.codex`.

- **MCP servers**: add entries to `programs.mcp.servers` in
  `modules/home/ai/default.nix`; both agents receive them. None are installed.
- **Skills**: create `modules/home/ai/skills/<name>/SKILL.md`; both agents pick
  up the directory automatically.

## Known limitations

- Claude Desktop for Linux is a beta that Anthropic supports on Debian/Ubuntu.
  This repository repackages the official `.deb` unchanged; it is not an
  Anthropic package. It does not auto-update: run `make update-claude`.
- The Claude Code binary inside Claude Desktop is downloaded and updated by the
  app at runtime, so it is not pinned by `flake.lock`. NixOS runs it through
  `nix-ld`.
- Cowork (Claude Desktop's VM feature) needs QEMU/OVMF, which are excluded by
  design; Computer Use and dictation are not available on Linux.
- Zed's built-in AI features are disabled (`disable_ai`). Turn them on in
  `modules/home/zed.nix` if you want them.
- Global C/C++ compilers have no global library include path (NixOS has none);
  use a devShell with the libraries and pkg-config.
- The desktop is tested in a VM with software rendering: login, session
  services, keyring, app windows, keybinding config, floating tools, the
  volume display, clipboard history, the power menu, the dock, the launcher,
  DPMS and toolchains are covered. Hyprpaper and Hyprlock start but cannot draw
  there (no GPU render node), so the wallpaper, the frosted glass and the lock
  screen are unverified visually, and the night light cannot change colours in
  the VM. How the springs, shadows and blur feel and perform on real hardware
  has to be judged on the laptop. Suspend, Bluetooth, audio
  devices, screen sharing, GPU acceleration, hardware video decoding and
  signing in to Claude/Codex must be checked on a real laptop.
- Zed downloads its macOS Classic theme extension on first start; until then it
  uses its default theme. Firefox installs uBlock Origin the same way.

## License

MIT, see [LICENSE](LICENSE). Original work by Alexander Nabokikh.
