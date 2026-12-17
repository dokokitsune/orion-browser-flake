{
  description = "Orion Browser Linux flake (built from source)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
  };

  outputs =
    {
      flake-parts,
      ...
    }@inputs:
    let
      sources = builtins.fromJSON (builtins.readFile ./sources.json);
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];

      flake.overlays.default =
        final: _prev:
        let
          reflect-cpp = final.callPackage ./reflect-cpp.nix {
            inherit (sources.reflect-cpp) version hash;
          };
        in
        {
          orion-browser = final.callPackage ./orion-browser.nix {
            inherit reflect-cpp;
            inherit (sources.orion-browser) version tag hash;
          };
        };

      perSystem =
        { pkgs, ... }:
        let
          reflect-cpp = pkgs.callPackage ./reflect-cpp.nix {
            inherit (sources.reflect-cpp) version hash;
          };
          orion-browser = pkgs.callPackage ./orion-browser.nix {
            inherit reflect-cpp;
            inherit (sources.orion-browser) version tag hash;
          };
          update = pkgs.writeShellApplication {
            name = "update-orion-sources";
            runtimeInputs = [
              pkgs.coreutils
              pkgs.curl
              pkgs.jq
            ];
            text = builtins.readFile ./update.sh;
          };
        in
        {
          packages = {
            inherit orion-browser reflect-cpp;
            default = orion-browser;
          };
          checks.update-script = update;
          apps = {
            default = {
              type = "app";
              program = pkgs.lib.getExe orion-browser;
              meta.description = "Launch Orion Browser";
            };
            update = {
              type = "app";
              program = pkgs.lib.getExe update;
              meta.description = "Update sources.json from upstream releases";
            };
          };
        };
    };
}
