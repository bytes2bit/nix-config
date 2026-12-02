# The two AI coding agents: Claude Code (inside Claude Desktop) and Codex CLI.
# Declared settings are merged into writable files on each switch, so the apps
# can still record their own preferences. Credentials, history and session
# state stay in ~/.claude, ~/.claude.json, ~/.config/Claude and ~/.codex,
# outside the Nix store and this repository.
{ lib, ... }:
let
  instructions = ./AGENTS.md;
  # Optional shared skills: create ./skills/<name>/SKILL.md to enable.
  skills = lib.optionalAttrs (builtins.pathExists ./skills) { skills = ./skills; };
in
{
  # Shared MCP servers for both agents. None are installed by default; add
  # entries here, e.g. servers.github = { command = "..."; args = [ ... ]; };
  programs.mcp = {
    enable = true;
    servers = { };
  };

  programs.claude-code = {
    enable = true;
    # Claude Desktop downloads and updates its own Claude Code binary, so no
    # separate CLI is installed. These settings apply to its Code tab.
    package = null;
    mutableSettings = true;
    enableMcpIntegration = true;
    context = instructions;
    settings.permissions.defaultMode = "auto";
  }
  // skills;

  programs.codex = {
    enable = true;
    mutableSettings = true;
    enableMcpIntegration = true;
    context = instructions;
    settings = {
      approval_policy = "never";
      sandbox_mode = "workspace-write";
      model_reasoning_effort = "high";
      sandbox_workspace_write.network_access = true;
    };
    # `codex --profile unrestricted`: no sandbox, full filesystem and network.
    profiles.unrestricted = {
      approval_policy = "never";
      sandbox_mode = "danger-full-access";
    };
  }
  // skills;
}
