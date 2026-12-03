# Zed: the primary editor. Settings stay writable (mutableUserSettings); the
# values below are merged in on every switch.
{ lib, pkgs, ... }:
let
  # Language servers and Node.js below are visible to Zed only, not on $PATH.
  editorOnly = with pkgs; [
    basedpyright
    ruff
    vtsls
    nodejs
  ];
in
{
  programs.zed-editor = {
    enable = true;
    extraPackages = editorOnly;

    # Languages not built into Zed. C/C++, Rust, Go, Python, JS/TS are built in.
    extensions = [
      "nix"
      "toml"
      "macos-classic"
    ];

    userSettings = {
      # Claude Desktop and Codex are the AI agents; Zed's own AI stays off.
      disable_ai = true;
      telemetry = {
        diagnostics = false;
        metrics = false;
      };
      auto_update = false;

      # Native macOS look, dark like the desktop; One Dark until the
      # extension has downloaded on first start.
      theme = {
        mode = "dark";
        dark = "macOS Classic Dark";
        light = "macOS Classic Light";
      };
      buffer_font_family = "JetBrains Mono";
      buffer_font_size = 14;
      ui_font_family = "Inter";
      ui_font_size = 15;

      # Quiet chrome: less to look at, nothing redrawing while idle.
      cursor_blink = false;
      current_line_highlight = "gutter";
      indent_guides.coloring = "indent_aware";
      inlay_hints.enabled = true;
      tab_bar.show_nav_history_buttons = false;
      title_bar.show_sign_in = false;

      format_on_save = "on";
      ensure_final_newline_on_save = true;
      remove_trailing_whitespace_on_save = true;

      # Pick up project devShells (`use flake` in .envrc) for terminals and LSPs.
      load_direnv = "shell_hook";
      terminal = {
        shell = "system";
        font_family = "JetBrains Mono";
      };

      # Zed's npm-based helpers (e.g. Prettier) run on Nix's Node.js
      # instead of a downloaded one.
      node = {
        path = lib.getExe pkgs.nodejs;
        npm_path = lib.getExe' pkgs.nodejs "npm";
      };

      # rust-analyzer, gopls, clangd and nixd are found on $PATH, so a
      # project devShell can provide its own versions. These three would
      # otherwise be downloaded, so point Zed at the Nix-built binaries.
      lsp = {
        basedpyright.binary = {
          path = lib.getExe' pkgs.basedpyright "basedpyright-langserver";
          arguments = [ "--stdio" ];
        };
        ruff.binary = {
          path = lib.getExe pkgs.ruff;
          arguments = [ "server" ];
        };
        vtsls.binary = {
          path = lib.getExe pkgs.vtsls;
          arguments = [ "--stdio" ];
        };
        nixd.settings.formatting.command = [ "nixfmt" ];
      };

      languages = {
        Nix = {
          language_servers = [
            "nixd"
            "!nil"
          ];
          formatter.external.command = "nixfmt";
        };
        Python.language_servers = [
          "basedpyright"
          "ruff"
          "!pyright"
          "!pylsp"
          "!ty"
        ];
      };
    };
  };

  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "text/plain"
    "text/markdown"
    "text/x-csrc"
    "text/x-chdr"
    "text/x-c++src"
    "text/x-c++hdr"
    "text/rust"
    "text/x-go"
    "text/x-python"
    "text/javascript"
    "application/javascript"
    "application/json"
    "application/toml"
    "application/x-shellscript"
    "application/x-yaml"
  ] (_: "dev.zed.Zed.desktop");
}
