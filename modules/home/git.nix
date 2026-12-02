# Identity (user.name / user.email) is set per host in hosts/<name>/default.nix.
{
  programs.git = {
    enable = true;
    settings = {
      init.defaultBranch = "main";
      pull.rebase = true;
      push.autoSetupRemote = true;
      fetch.prune = true;
    };
  };

  # `gh auth login` stores its token in ~/.config/gh/hosts.yml (mutable);
  # gh also serves as Git's credential helper for github.com.
  programs.gh = {
    enable = true;
    gitCredentialHelper.enable = true;
    settings.git_protocol = "https";
  };
}
