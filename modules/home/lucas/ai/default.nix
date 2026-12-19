{ pkgs, ... }:

{
  home.packages = [
    pkgs.antigravity-cli
    pkgs.claude-code
    pkgs.codex-login
  ];

  # each client keeps ownership of its other settings
  home.file = {
    ".claude/CLAUDE.md".source = ./bootstrap.md;
    ".codex/AGENTS.md".source = ./bootstrap.md;
    ".gemini/GEMINI.md".source = ./bootstrap.md;
  };
}
