# Global development toolchains, pinned by flake.lock. Projects that need other
# versions or native libraries use a flake devShell plus `use flake` in .envrc.
{ lib, pkgs, ... }:
{
  home.packages = with pkgs; [
    # C and C++. Both wrappers ship cc/c++; GCC owns those names, Clang is
    # available as clang/clang++. clangd comes from clang-tools.
    (lib.hiPrio gcc)
    clang
    clang-tools
    gdb
    cmake
    gnumake
    ninja
    pkg-config

    # Rust (one toolchain from nixpkgs, no rustup)
    rustc
    cargo
    rustfmt
    clippy
    rust-analyzer

    # Go
    go
    gopls

    # JavaScript and TypeScript: Bun is the runtime and package manager.
    bun

    # Python: uv manages projects and dependencies.
    python3
    uv

    # Nix
    nixd
    nixfmt

    # Measuring: benchmarks (hyperfine), CPU profiles (perf), syscalls (strace).
    hyperfine
    perf
    strace
  ];

  # rust-analyzer needs the standard library sources of the same rustc.
  home.sessionVariables.RUST_SRC_PATH = "${pkgs.rustPlatform.rustLibSrc}";
}
