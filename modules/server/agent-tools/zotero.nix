{
  stdenv,
  runCommand,
  zotero-mcp,
}:

let
  inherit (stdenv.hostPlatform) system;
  # match the interpreter used by the upstream application
  python = zotero-mcp.inputs.nixpkgs.legacyPackages.${system}.python3;
  zotero = zotero-mcp.packages.${system}.default.overridePythonAttrs (old: {
    dependencies = old.dependencies ++ [ python.pkgs.pymupdf ];
    pythonImportsCheck = old.pythonImportsCheck ++ [ "zotero_mcp._pymupdf" ];
  });
in
runCommand "zotero-cli"
  {
    # an interpreter with the MCP server and its libraries
    passthru.python = python.withPackages (_: [ (python.pkgs.toPythonModule zotero) ]);
  }
  ''
    mkdir -p "$out/bin"
    ln -s ${zotero}/bin/zotero-cli "$out/bin/"
    "$out/bin/zotero-cli" annotations create --help > /dev/null
  ''
