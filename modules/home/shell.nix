{ config, ... }:
{
  programs.zsh = {
    enable = true;
    enableCompletion = true;
    history = {
      path = "${config.xdg.stateHome}/zsh/history";
      size = 50000;
      save = 50000;
      share = true;
      extended = true;
      ignoreDups = true;
      ignoreSpace = true;
    };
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
    };
  };

  # Per-project environments: `use flake` in .envrc, cached by nix-direnv.
  programs.direnv = {
    enable = true;
    nix-direnv.enable = true;
    config.global.hide_env_diff = true;
  };

  home.sessionVariables = {
    EDITOR = "nano";
    VISUAL = "zeditor --wait";
  };
}
