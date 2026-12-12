{
  description = "My personal Nix packages for x86_64-linux";

  # The updater manages stable upstream inputs in this literal block.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    strata.url = "github:lgse/strata/v1.3.1";
    strata.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";
      externalInputs = builtins.removeAttrs inputs [ "self" "nixpkgs" ];

      mkPackages =
        packagePkgs:
        packagePkgs.lib.filesystem.packagesFromDirectoryRecursive {
          callPackage = packagePkgs.lib.callPackageWith (
            packagePkgs // { upstreamFlakes = externalInputs; }
          );
          directory = ./pkgs;
        };

      pkgs = import nixpkgs {
        inherit system;
        config.allowUnfree = true;
      };
    in
    {
      packages.${system} = mkPackages pkgs;
      overlays.default = final: _prev: mkPackages final;
    };
}
