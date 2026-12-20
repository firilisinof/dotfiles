{
  config,
  lib,
  pkgs,
  ...
}:

let
  # AppStream validates Linux desktop metadata and pulls in Wayland on macOS
  zathuraPackages = pkgs.zathuraPkgs.overrideScope (_: _: { appstream = null; });
  jdk = pkgs.temurin-bin-21;
  # macOS resets the environment between the zsh startup files, so each one repeats it
  environment = ''
    export SSH_AUTH_SOCK="$HOME/Library/Containers/com.bitwarden.desktop/Data/.bitwarden-ssh-agent.sock"
    export TERMINFO_DIRS="${pkgs.ghostty-bin.terminfo}/share/terminfo:/usr/share/terminfo:"
  '';
in
{
  imports = [
    ./default.nix
    ./ghostty
    ./packages
    ./direnv
  ];

  # more specific file types take precedence over the generic text and source handlers
  home.activation.defaultTextEditor = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    # macOS assigns .nix a dynamic type derived from its extension
    for type in public.text public.plain-text public.source-code dyn.ah62d4rv4ge8064p2 \
      public.json public.yaml public.xml public.toml public.python-script \
      public.shell-script public.bash-script public.zsh-script com.netscape.javascript-source; do
      run ${pkgs.duti}/bin/duti -s com.microsoft.VSCode "$type" all
    done
  '';

  home.activation.defaultTerminal = lib.hm.dag.entryAfter [ "copyApps" ] ''
    run ${pkgs.duti}/bin/duti -s com.mitchellh.ghostty public.unix-executable all
    run ${pkgs.duti}/bin/duti -s com.mitchellh.ghostty com.apple.terminal.shell-script all
  '';

  home.file.".local/share/java/jdk21".source = "${jdk}";
  home.packages = [
    (pkgs.writeShellScriptBin "obsidian" ''
      exec /Applications/Obsidian.app/Contents/MacOS/obsidian-cli "$@"
    '')
    # preserve vendor signatures by skipping bundle fixups
    (pkgs.anki-bin.overrideAttrs { dontFixup = true; })
    pkgs.firefox-bin-unwrapped
    pkgs.google-chrome
    (zathuraPackages.zathuraWrapper.override { plugins = [ zathuraPackages.zathura_pdf_poppler ]; })
  ];
  home.sessionPath = [
    "/opt/homebrew/bin"
    "/opt/homebrew/sbin"
    "/Library/TeX/texbin"
  ];

  programs.zsh = {
    envExtra = lib.mkAfter environment;
    profileExtra = lib.mkBefore (
      ''
        eval "$(/opt/homebrew/bin/brew shellenv zsh)"
      ''
      + environment
    );
    initContent = lib.mkMerge [
      (lib.mkOrder 500 environment)
      (lib.mkOrder 550 "fpath=(/opt/homebrew/share/zsh/site-functions $fpath)")
    ];
  };

  programs.ssh.settings."*".IdentityAgent =
    "${config.home.homeDirectory}/Library/Containers/com.bitwarden.desktop/Data/.bitwarden-ssh-agent.sock";
}
