{
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "zap";
    };
    taps = [ "nikitabobko/tap" ];
    brews = [
      "mas"
    ];
    casks = [
      "nikitabobko/tap/aerospace"
      "antigravity"
      "beeper"
      "chatgpt"
      "claude"
      "discord"
      "font-archivo"
      "font-roboto"
      "font-roboto-condensed"
      "font-roboto-mono"
      "font-roboto-mono-nerd-font"
      "font-roboto-serif"
      "font-roboto-slab"
      "font-space-mono"
      "mactex-no-gui"
      "mullvad-vpn"
      "nextcloud"
      "obs"
      "obsidian"
      "osu"
      "steam"
      "tailscale-app"
      "visual-studio-code"
      "vlc"
      "zed"
      "zotero"
    ];
    masApps = {
      Amphetamine = 937984704;
      Bitwarden = 1352778147;
      Numbers = 361304891;
      "Obsidian Web Clipper" = 6720708363;
      Xcode = 497799835;
      "uBlock Origin Lite" = 6745342698;
    };
  };
}
