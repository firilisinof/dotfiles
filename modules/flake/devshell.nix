{ inputs, ... }:

{
  perSystem =
    {
      config,
      pkgs,
      system,
      ...
    }:
    {
      devShells.default = pkgs.mkShellNoCC {
        packages = [
          config.treefmt.build.wrapper
          inputs.colmena.packages.${system}.colmena
          pkgs.age
          pkgs.sops
          pkgs.ssh-to-age
        ];
      };
    };
}
