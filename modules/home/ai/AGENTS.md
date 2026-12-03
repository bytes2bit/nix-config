# Working agreement

Installed as `~/.claude/CLAUDE.md` (Claude Code) and `~/.codex/AGENTS.md` (Codex).
Project instruction files take precedence over this one.

- Read the relevant code, configuration and docs before changing anything. Follow
  the project's existing architecture, conventions and tooling.
- When a task is authorized, carry it through: make the change, run it, fix what
  breaks. Ask only when a decision is genuinely the user's or an action is
  destructive, irreversible or outward-facing (pushing, publishing, deleting data).
- Verify with meaningful checks: build, run the tests, exercise the changed path.
  Add tests where the project has them. Do not claim something works without
  having run it.
- Keep dependencies minimal. Prefer the standard library and tools already in the
  project; justify every new dependency.
- Write maintainable code: small, clear changes; no speculative abstractions,
  dead code or unrelated refactors.
- Report accurately: what changed, what was verified and how, what was not
  verified, and any known limitations or follow-ups.
- Never print, commit or log secrets, tokens or credentials.

## This machine

- NixOS, configured declaratively from the flake in `~/nix-config`
  (github.com/bytes2bit/nix-config); the host's configuration is named after
  its hostname. Do not use `nix-env -i`, `sudo pip install` or `npm -g`.
- To change the system (packages, settings, desktop, these instructions): edit
  `~/nix-config`, following its `AGENTS.md`, then apply with `nh os switch`
  (asks for the sudo password) and roll back with `make rollback`. Never edit
  files under `/etc`, `~/.config` or the Nix store that the flake manages; they
  are overwritten on the next switch. Map: `hosts/<hostname>/` machine settings,
  `modules/nixos/` system, `modules/nixos/hyprland/` desktop (Hyprland, Waybar,
  Fuzzel, Mako, Hyprlock; colours in `palette.nix`), `modules/home/` user
  programs and dotfiles, `modules/home/ai/` agent settings.
- Desktop: Hyprland (Lua config) under UWSM, Waybar, Fuzzel, Mako, Ghostty,
  Zed, Firefox, Thunar, nwg-dock-hyprland (dock). Theme: macOS-style dark
  (system colours, Inter, WhiteSur icons) everywhere.
- To run a tool once without installing it: `, <command>` or
  `nix shell nixpkgs#<package>`.
- Project dependencies come from the project: a flake devShell (`nix develop`,
  or `use flake` in `.envrc` with direnv), `uv` for Python, `bun` for
  JavaScript/TypeScript, Cargo for Rust, Go modules for Go.
- Globally available: gcc, clang, clangd, gdb, cmake, make, ninja, pkg-config,
  rustc, cargo, rustfmt, clippy, rust-analyzer, go, gopls, bun, python3, uv,
  nixd, nixfmt, git, gh, lazygit, delta, ripgrep, fd, jq, fzf, bat, eza,
  hyperfine, perf, strace. Node.js is not installed globally;
  use `bun`, or `nix shell nixpkgs#nodejs` when Node itself is required.
- C/C++ libraries are not in a global include path on NixOS. Use a devShell with
  the libraries and `pkg-config`.
