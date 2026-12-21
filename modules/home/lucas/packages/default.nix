{ pkgs, ... }:

{
  home.packages = [
    pkgs.autoconf
    pkgs.automake
    pkgs.bash
    pkgs.binutils
    pkgs.cmake
    pkgs.coreutils
    pkgs.defuddle
    pkgs.e2fsprogs
    pkgs.fd
    pkgs.ffmpeg
    pkgs.findutils
    pkgs.gnumake
    pkgs.jq
    (pkgs.callPackage ./knap.nix { })
    pkgs.libtool
    pkgs.meson
    pkgs.nasm
    pkgs.ninja
    pkgs.nixfmt
    pkgs.nodejs_22
    (pkgs.pkgconf.overrideAttrs (old: {
      installPhase = old.installPhase + ''
        ln -s pkgconf "$out/bin/pkg-config"
      '';
    }))
    pkgs.python314
    pkgs.ripgrep
    pkgs.rom
    pkgs.rsync
    pkgs.rustup
    pkgs.typst
    # fonts for Typst documents, which do not see the ones inside MacTeX
    pkgs.atkinson-hyperlegible-next
    pkgs.liberation_ttf
    pkgs.libertine
    pkgs.tex-gyre.pagella
    pkgs.util-linux
    pkgs.uv
    pkgs.wget
    pkgs.yt-dlp
    pkgs.nil
    pkgs.eza
  ];
}
