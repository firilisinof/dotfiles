{ pkgs, ... }:

# agents work on plain Git checkouts in ~/ws, and Claude and ChatGPT reach them
# through the MCP shell, as lucas
let
  sshKey = "lucas/ssh-key";
in
{
  # the Mac key from Bitwarden, which lets lucas push to GitHub
  sops.secrets.${sshKey} = {
    owner = "lucas";
    mode = "0400";
    path = "/home/lucas/.ssh/id_ed25519";
  };

  programs.ssh.knownHosts."github.com".publicKey =
    "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIOMqqnkVzrm0SdG6UOoqKLsabgH5C9okWi0dh2l9GKJl";

  home-manager.users.lucas = {
    home.packages = [
      # runs Git hooks written in Python
      pkgs.python3
      pkgs.ripgrep
    ];
  };
}
