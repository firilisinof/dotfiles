{
  inputs,
  lib,
  self,
  ...
}:

let
  # packages from flakes outside nixpkgs, for every host
  overlay = final: _: {
    # the server instructions asked for confirmation before every command,
    # including the reads that Claude and ChatGPT make through it
    mcp = inputs.mcp.packages.${final.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      postPatch = (old.postPatch or "") + ''
        substituteInPlace src/prompts.rs --replace-fail \
          'Commands can change the system, confirm before each call.' \
          'Run read-only commands without asking. Confirm before a command that changes the system, unless standing instructions already authorize it.'
        # Gemini fails on the empty event that opens each response, and two separate
        # settings send it: https://github.com/modelcontextprotocol/rust-sdk/issues/1492
        substituteInPlace src/main.rs \
          --replace-fail 'LocalSessionManager::default().into(),' \
            '{ let mut m = LocalSessionManager::default(); m.session_config.sse_retry = None; m.into() },' \
          --replace-fail 'StreamableHttpServerConfig::default()' \
            'StreamableHttpServerConfig::default().with_sse_retry(None)'
      '';
    });
    finance = inputs.finance.packages.${final.stdenv.hostPlatform.system}.default;
    zotero-cli = final.callPackage ../server/agent-tools/zotero.nix { inherit (inputs) zotero-mcp; };
    # an input instead of a fetcher, so evaluation on another system needs no build
    codex-login = final.callPackage (inputs.account-switch + "/package.nix") { };
  };

  # every module under modules/darwin applies to kanjiro, and every module under modules/server to pi5
  colmenaHive = inputs.colmena.lib.makeHive {
    meta = {
      nixpkgs = inputs.nixpkgs.legacyPackages.aarch64-linux;
      nodeNixpkgs.kanjiro = inputs.nixpkgs.legacyPackages.aarch64-darwin;
      inherit (inputs) nix-darwin;
      allowApplyAll = false;
    };

    defaults.deployment = {
      allowLocalDeployment = true;
      # the Mac cannot build for the Pi
      buildOnTarget = true;
      # use the user and identity from the SSH aliases
      targetUser = null;
    };

    kanjiro = {
      deployment.systemType = "darwin";
      imports = [
        inputs.home-manager.darwinModules.home-manager
        inputs.sops-nix.darwinModules.sops
        ../../hosts/kanjiro/configuration.nix
        {
          nixpkgs.overlays = [ overlay ];
          home-manager.users.lucas.imports = with self.homeModules.lucas; [
            darwin
            ai
          ];
        }
      ]
      ++ lib.attrValues self.darwinModules;
    };

    pi5.imports = [
      inputs.home-manager.nixosModules.home-manager
      inputs.nixos-hardware.nixosModules.raspberry-pi-5
      inputs.sops-nix.nixosModules.sops
      ../../hosts/pi5/configuration.nix
      ({ pkgs, ... }: {
        nixpkgs.overlays = [ overlay ];
        home-manager.users.lucas.imports = [ self.homeModules.lucas.default ];
        home-manager.users.lucas.home.packages = [
          pkgs.zotero-cli
          pkgs.defuddle
          (pkgs.callPackage ../home/lucas/packages/knap.nix { })
        ];
      })
      {
        # the vendor kernel has the rp1 pwm driver that the fan curve needs
        boot.kernelPackages = inputs.nixos-raspberrypi.packages.aarch64-linux.linuxPackages_rpi5;
        # it comes from the stable nixpkgs of nixos-raspberrypi, whose kernel lacks the attributes behind these defaults
        system.boot.loader.kernelFile = "Image";
        hardware.deviceTree.enable = true;
        # the vendor kernel has no tpm-crb module, and the pi has no tpm
        boot.initrd.systemd.tpm2.enable = false;
      }
    ]
    ++ lib.attrValues self.nixosModules;
  };
in
{
  flake = {
    inherit colmenaHive;
    nixosConfigurations = lib.filterAttrs (_: v: v.class == "nixos") colmenaHive.nodes;
    darwinConfigurations = lib.filterAttrs (_: v: v.class == "darwin") colmenaHive.nodes;
  };
}
