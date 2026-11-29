{
  description = "Orion Browser Linux flake (built from source)";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };
    orion-linux = {
      url = "github:DoublOne-Studios/orion-linux";
      flake = false;
    };
  };

  outputs =
    {
      flake-parts,
      orion-linux,
      ...
    }@inputs:
    let
      sources = builtins.fromJSON (builtins.readFile ./sources.json);
      date =
        let
          d = orion-linux.lastModifiedDate;
        in
        "${builtins.substring 0 4 d}-${builtins.substring 4 2 d}-${builtins.substring 6 2 d}";
    in
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      perSystem =
        { pkgs, ... }:
        let
          reflect-cpp = pkgs.callPackage ./reflect-cpp.nix {
            inherit (sources.reflect-cpp) version hash;
          };
          orion-browser = pkgs.callPackage ./orion-browser.nix {
            inherit reflect-cpp;
            src = orion-linux;
            version = "${sources.orion-browser.version}-unstable-${date}";
          };
        in
        {
          packages = {
            inherit orion-browser reflect-cpp;
            default = orion-browser;
          };
          apps.default = {
            type = "app";
            program = pkgs.lib.getExe orion-browser;
          };
        };
    };
}
