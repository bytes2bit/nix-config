# Zsh and the command-line tools that change how it feels: fuzzy history and
# file search (fzf), jumping to directories (zoxide), listings with Git status
# (eza) and highlighted pagers (bat). Colours come from the terminal's ANSI
# palette, so they follow Ghostty's theme.
{ config, ... }:
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    autosuggestion.enable = true;
    syntaxHighlighting.enable = true;
    autocd = true;
    history = {
      path = "${config.xdg.stateHome}/zsh/history";
      size = 50000;
      save = 50000;
      share = true;
      extended = true;
      ignoreDups = true;
      ignoreSpace = true;
    };
    # Ctrl+Left/Right jump words and Ctrl+Backspace deletes one, as in Zed and
    # Firefox; Home, End and Delete do what they say.
    initContent = ''
      bindkey '^[[1;5D' backward-word
      bindkey '^[[1;5C' forward-word
      bindkey '^H' backward-kill-word
      bindkey '^[[H' beginning-of-line
      bindkey '^[[F' end-of-line
      bindkey '^[[3~' delete-char
      zstyle ':completion:*' menu select
      zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
    '';
  };

  programs.starship = {
    enable = true;
    settings = {
      add_newline = false;
      format =
        "$username$hostname$directory"
        + "$git_branch$git_commit$git_state$git_status"
        + "$nix_shell$cmd_duration"
        + "$line_break$jobs$status$character";
      directory = {
        style = "bold blue";
        truncation_length = 4;
      };
      git_branch.style = "bold purple";
      nix_shell = {
        format = "[$symbol$name]($style) ";
        symbol = "nix ";
        style = "cyan";
      };
      cmd_duration.style = "yellow";
      character = {
        success_symbol = "[❯](bold green)";
        error_symbol = "[❯](bold red)";
      };
    };
  };

  # Ctrl+R history, Ctrl+T files, Alt+C directories, all through fd.
  programs.fzf = {
    enable = true;
    defaultCommand = "fd --type f --hidden --exclude .git";
    fileWidget.command = "fd --type f --hidden --exclude .git";
    changeDirWidget.command = "fd --type d --hidden --exclude .git";
    defaultOptions = [
      "--height=40%"
      "--layout=reverse"
      "--border=rounded"
      "--info=inline-right"
      "--color=16,border:8,gutter:-1"
    ];
  };

  # `cd` learns: `cd proj` jumps to the most used directory matching "proj".
  programs.zoxide = {
    enable = true;
    options = [
      "--cmd"
      "cd"
    ];
  };

  # ls, ll, la, lt (tree)
  programs.eza = {
    enable = true;
    icons = "auto";
    git = true;
    extraOptions = [
      "--group-directories-first"
      "--header"
    ];
  };

  programs.bat = {
    enable = true;
    config.theme = "ansi";
  };

  programs.btop = {
    enable = true;
    settings = {
      color_theme = "TTY";
      theme_background = false;
      vim_keys = true;
      update_ms = 2000;
    };
  };

  programs.fastfetch.enable = true;

  # Unknown command? Zsh says which package has it. `, cmd` runs it once.
  programs.nix-index.enable = true;
  programs.nix-index-database.comma.enable = true;

  # Per-project environments: `use flake` in .envrc, cached by nix-direnv.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
  };

  home.sessionVariables = {
    EDITOR = "nano";
    VISUAL = "zeditor --wait";
    # Man pages through bat: highlighted and paged.
    MANPAGER = "sh -c 'col -bx | bat -l man -p'";
    MANROFFOPT = "-c";
  };
}
