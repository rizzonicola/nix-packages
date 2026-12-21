{
  description = "My personal Nix packages for x86_64-linux";

  # The updater manages stable upstream inputs in this literal block.
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";
    strata.url = "github:lgse/strata/v1.5.0";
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

      # CuteFish is vendored and pinned under cutefish/ (outside pkgs/, so the
      # automatic update workflow never touches it).
      cutefishPackages =
        packagePkgs:
        packagePkgs.lib.filterAttrs
          (_: v: builtins.isAttrs v && (v.type or null) == "derivation")
          (packagePkgs.callPackage ./cutefish/pkgs/desktops/cutefish/scope.nix { });
    in
    {
      packages.${system} = mkPackages pkgs // cutefishPackages pkgs;
      overlays.default = final: _prev: mkPackages final // cutefishPackages final;
      nixosModules.cutefish = ./cutefish/modules/cutefish.nix;
    };
}
