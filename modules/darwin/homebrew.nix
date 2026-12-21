{ config, ... }:

{
  homebrew = {
    enable = true;
    onActivation = {
      autoUpdate = false;
      upgrade = false;
      cleanup = "zap";
    };
    taps = [
      "beeper/tap"
      "dr-kbadawi/ttntfs"
      "saffsanity/sill"
      "stuible/tap"
    ];
    brews = [
      "beeper/tap/cli"
      "mas"
    ];
    casks = [
      "antigravity"
      "beeper"
      "chatgpt"
      "claude"
      "codex"
      "discord"
      "dr-kbadawi/ttntfs/ttntfs"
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
      "saffsanity/sill/sill"
      "steam"
      "stuible/tap/disbar"
      "tailscale-app"
      "visual-studio-code"
      "vlc"
      "zotero"
      "todoist-app"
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

  # the cask installs the CLI and starts the daemon before postActivation
  system.activationScripts.postActivation.text = ''
    sudo -u ${config.system.primaryUser} -- /usr/local/bin/mullvad auto-connect set off
    sudo -u ${config.system.primaryUser} -- /usr/local/bin/mullvad tunnel set quantum-resistant on
  '';
}
