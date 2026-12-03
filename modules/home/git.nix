# Identity (user.name / user.email) is set per host in hosts/<name>/default.nix.
{
  programs.git = {
    enable = true;
    settings = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
      rebase.autoStash = true;
      merge.conflictStyle = "zdiff3";
      diff.algorithm = "histogram";
      rerere.enabled = true;
      branch.sort = "-committerdate";
    };
  };

  # Side-by-side, syntax-highlighted diffs in git and lazygit.
  programs.delta = {
    enable = true;
    enableGitIntegration = true;
    options = {
      navigate = true;
      line-numbers = true;
      syntax-theme = "ansi";
    };
  };

  # Terminal UI for staging hunks, rebasing and resolving conflicts: `lg`.
  programs.lazygit = {
    enable = true;
    settings = {
      gui = {
        nerdFontsVersion = "3";
        showRandomTip = false;
        border = "rounded";
      };
      git.diffRenderers = [ { command = "delta --paging=never"; } ];
      update.method = "never";
      disableStartupPopups = true;
    };
  };
  programs.zsh.shellAliases.lg = "lazygit";

  # `gh auth login` stores its token in ~/.config/gh/hosts.yml (mutable);
  # gh also serves as Git's credential helper for github.com.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings.git_protocol = "https";
  };
}
