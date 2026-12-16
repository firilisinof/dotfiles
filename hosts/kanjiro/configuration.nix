{
  nixpkgs.hostPlatform = "aarch64-darwin";
  networking.hostName = "kanjiro";
  networking.localHostName = "kanjiro";
  system.primaryUser = "lucas";
  users.users.lucas.home = "/Users/lucas";
  system.stateVersion = 6;
  dotfiles.aerospace.enable = true;

  home-manager.users.lucas = {
    home.stateVersion = "26.05";
  };
}
