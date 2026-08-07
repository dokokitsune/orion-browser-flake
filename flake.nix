{
  description = "Orian Browser flake";
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
  };

  outputs =
    {
      self,
      nixpkgs,
      flake-parts,
      ...
    }@inputs:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      perSystem =
        { system, pkgs, ... }:

        let
          sources = builtins.fromJSON (builtins.readFile ./sources.json);
          orion-browser = pkgs.callPackage ./orion-browser.nix {
            inherit (sources.${system}) arch commit;
            inherit (sources) version appId;
            inherit (sources.remote) branch;
            remoteName = sources.remote.name;
            remoteUrl = sources.remote.flatpakrepo;
          };
        in
        {
          packages = {
            default = orion-browser;
          };
          apps.default = {
            type = "app";
            program = "${orion-browser}/bin/orion-browser";
          };

        };
    };

}
