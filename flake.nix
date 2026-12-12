{
  description = "My personal Nix packages for x86_64-linux";

  inputs = builtins.fromJSON (builtins.readFile ./flake-inputs.json);

  outputs =
    inputs@{ nixpkgs, ... }:
    let
      system = "x86_64-linux";
      externalInputs = builtins.removeAttrs inputs [ "self" "nixpkgs" ];

      mkPackages =
        packagePkgs:
        packagePkgs.lib.filesystem.packagesFromDirectoryRecursive {
          callPackage = packagePkgs.lib.callPackageWith (packagePkgs // externalInputs);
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
