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

- NixOS, configured declaratively from a flake. Do not use `nix-env -i`, `sudo
  pip install` or `npm -g`; system changes belong in the configuration repository.
- Project dependencies come from the project: a flake devShell (`nix develop`,
  or `use flake` in `.envrc` with direnv), `uv` for Python, `bun` for
  JavaScript/TypeScript, Cargo for Rust, Go modules for Go.
- Globally available: gcc, clang, clangd, gdb, cmake, make, ninja, pkg-config,
  rustc, cargo, rustfmt, clippy, rust-analyzer, go, gopls, bun, python3, uv,
  nixd, nixfmt, git, gh, ripgrep, fd, jq. Node.js is not installed globally;
  use `bun`, or `nix shell nixpkgs#nodejs` when Node itself is required.
- C/C++ libraries are not in a global include path on NixOS. Use a devShell with
  the libraries and `pkg-config`.
