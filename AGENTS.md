# AGENTS.md

Guidance for people and AI agents changing this repository.

## Purpose

A deliberately minimal NixOS developer workstation. Its owners are experienced
developers new to NixOS who want to read and own every line. Minimalism is a
requirement, not a preference.

## Architecture

- `flake.nix` wires each host directly with `nixpkgs.lib.nixosSystem`. Inputs:
  nixpkgs (unstable), home-manager, sops-nix, nix-index-database. No
  flake-parts, Snowfall or other frameworks.
- `hosts/<name>/` holds everything machine-specific: `hardware.nix` (generated
  by `nixos-generate-config`, never hand-written), hostname, `user.name`,
  `system.stateVersion`, timezone, locale, keyboard, Git identity, GPU options,
  host secrets. `hosts/vm` is the CI/test host.
- `modules/nixos/base.nix` is the baseline every host imports. It imports
  `claude-desktop.nix` and `hyprland/`, and Home Manager with
  `modules/home/base.nix` for `user.name`.
- `modules/nixos/hyprland/` follows upstream's desktop convention:
  `default.nix` (system), `session.nix` (Home Manager session), `hyprland.lua`.
  `palette.nix` holds the desktop colours (macOS-style dark) as plain data, and
  `wallpaper.nix` draws the wallpaper from it at build time.
- `modules/home/` holds desktop-independent user configuration, one file per
  concern; `modules/home/ai/` the agent settings and shared instructions.
- `pkgs/claude-desktop/` packages Anthropic's official `.deb`.
- `tests/vm.nix` is the end-to-end test; `checks` in `flake.nix` exposes it.

## Conventions

- The only custom option is `user.name`. Settings live in the module that uses
  them; there is no shared preferences layer. The one exception is colour:
  desktop modules import `palette.nix`, Ghostty ("Apple System Colors") and Zed
  ("macOS Classic Dark") use matching built-in themes, and terminal tools use
  ANSI colour names so they follow the terminal.
- Use native NixOS and Home Manager options. Write a custom option, overlay,
  wrapper or script only when no native option exists, and say why in a comment.
- New system feature: `modules/nixos/<name>.nix`, imported from `base.nix` if
  every machine needs it, otherwise from the hosts that do. New user feature:
  `modules/home/<name>.nix`, imported from `modules/home/base.nix`.
- Comments explain why, not what.
- Format with `make fmt` (nixfmt). `git add` new files before evaluating:
  flakes ignore untracked files.

## Minimalism rules

- Add software only for an existing, stated requirement. No "might be useful".
- One tool per job: one terminal, browser, editor, launcher, notifier, bar.
- No empty or placeholder modules for future features.
- Prefer a package's closure over global installation for helper runtimes
  (Zed gets Node.js and its language servers via `extraPackages`, not `$PATH`).
- Efficiency is a requirement: no blinking cursors or animations that run
  while idle; windows stay opaque, and blur is limited to the bar, dock,
  launcher and notifications with `xray` (it blurs the cached wallpaper, not
  live content). No resident daemon where an existing one can do the job (the
  volume display is a Mako notification; the dock is the one exception, and it
  is event-driven). Check what a new
  package pulls into the closure (`nix why-depends`) and trim heavy optional
  dependencies (see the cursor, icon and cliphist overrides in `session.nix`).
- Excluded unless explicitly requested: other desktops, editors, browsers, AI
  agents; Docker/Podman, Kubernetes, VMs, databases, local LLMs, cloud CLIs,
  games, office suites, disko, impermanence.

## State and secrets

- Declarative: everything in this repository. Mutable: credentials, tokens,
  browser profiles, agent history, app caches. Keep them apart.
- Agent settings use Home Manager's `mutableSettings` merge so apps can still
  write their own files.
- Secrets only through sops-nix (`docs/secrets.md`). Never put a secret value
  in a Nix expression, the store, Git history or CI logs. The repository must
  evaluate and build without any private key.

## Verification

Before committing:

```sh
make fmt-check
make eval        # nix flake check --no-build
make test        # VM boot, desktop session, apps, toolchains, secrets
```

`make test` needs KVM and uses software rendering: it proves services start,
configs parse and windows open. It does not prove hardware behaviour (suspend,
GPU, Bluetooth devices, audio devices). Never claim those were tested unless
they were tested on a laptop.
