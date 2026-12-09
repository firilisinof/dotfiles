{ config, lib, ... }:

{
  options.dotfiles.aerospace.enable = lib.mkEnableOption "AeroSpace window management";

  config = lib.mkIf config.dotfiles.aerospace.enable {
    homebrew.taps = [ "nikitabobko/tap" ];
    homebrew.casks = [ "nikitabobko/tap/aerospace" ];
    home-manager.users.${config.system.primaryUser}.imports = [ ../home/lucas/aerospace ];
  };
}
