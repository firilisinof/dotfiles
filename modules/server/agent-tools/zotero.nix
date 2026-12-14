{
  stdenv,
  runCommand,
  zotero-mcp,
}:

let
  inherit (stdenv.hostPlatform) system;
  # match the interpreter used by the upstream application
  python = zotero-mcp.inputs.nixpkgs.legacyPackages.${system}.python3Packages;
  zotero = zotero-mcp.packages.${system}.default.overridePythonAttrs (old: {
    dependencies = old.dependencies ++ [ python.pymupdf ];
    pythonImportsCheck = old.pythonImportsCheck ++ [ "zotero_mcp._pymupdf" ];
  });
in
runCommand "zotero-cli" { } ''
  mkdir -p "$out/bin"
  ln -s ${zotero}/bin/zotero-cli "$out/bin/"
  "$out/bin/zotero-cli" annotations create --help > /dev/null
''
