# Orion Browser

> [!IMPORTANT]
> Kagi ceased development of Orion for Linux on October 2nd, 2026, and passed development on to [DoublOne Studios](https://github.com/DoublOne-Studios/orion-linux).

A Nix flake that builds [Orion Browser for Linux](https://github.com/DoublOne-Studios/orion-linux) natively from source using `nixpkgs` system dependencies (GTK4, libadwaita, WebKitGTK 6.0, GStreamer, etc.).

> [!CAUTION]
> Orion for Linux is still early, experimental software. Report browser bugs upstream at [DoublOne-Studios/orion-linux](https://github.com/DoublOne-Studios/orion-linux/issues), and Nix packaging or build issues in this repository.

## Supported Architectures
- `x86_64-linux`
- `aarch64-linux`

## Installation

Add this flake to your NixOS configuration:

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    orion-browser = {
      url = "github:dokokitsune/orion-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { nixpkgs, orion-browser, ... }: {
    nixosConfigurations.yourhostname = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./configuration.nix
        ({ pkgs, ... }: {
          environment.systemPackages = [
            orion-browser.packages.${pkgs.stdenv.hostPlatform.system}.default
          ];
        })
      ];
    };
  };
}
```

> [!IMPORTANT]
> Keep `inputs.nixpkgs.follows = "nixpkgs";`. Orion must be built against the same Mesa version as your system's graphics drivers. Without it, the flake's pinned `nixpkgs` can drift from your system's, causing pages to crash with `Could not create default EGL display: EGL_BAD_PARAMETER`.

## Running Directly

You can also run Orion directly without installing it:

```bash
nix run github:dokokitsune/orion-browser-flake
```

If your system uses a different `nixpkgs` revision than the flake's `flake.lock`, override the `nixpkgs` input to avoid Mesa/EGL mismatches:

```bash
nix run --override-input nixpkgs nixpkgs github:dokokitsune/orion-browser-flake
```

## Flake Outputs

- `packages.<system>.default` / `packages.<system>.orion-browser`: Orion Browser built from source, providing the `orion-browser` binary, `com.kagi.Orion.native` desktop entry, and icons.
- `packages.<system>.reflect-cpp`: `reflect-cpp` C++20 serialization library packaged as a build dependency.
- `overlays.default`: Adds `orion-browser` to `pkgs`.
- `apps.<system>.default`: Launches `orion-browser`.
- `apps.<system>.update`: Updates `sources.json` to the latest upstream release.

## Updating

Upstream versions and hashes are tracked in `sources.json` and checked automatically every 6 hours by `.github/workflows/update.yml`, which builds `orion-browser` and opens a pull request when DoublOne Studios publishes a new release.

To update locally:

```bash
nix run .#update
nix build
```

You can also pass `--reflect-cpp` (or `--all`) to check `getml/reflect-cpp` updates, or `--force` to re-fetch hashes:

```bash
nix run .#update -- --all
```
