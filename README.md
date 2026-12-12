# nix-packages

Personal Nix packages for `x86_64-linux`, exposed as a flake.

The repository supports three package sources:

1. **Local Nix package definitions** in `pkgs/<name>/package.nix`.
2. **Upstream binary releases**, packaged with the templates in `templates/`.
3. **Trusted upstream Nix flakes**, imported from their original flake outputs and pinned in `flake.lock`.

## Usage from a NixOS flake

Add the input to your system flake:

```nix
inputs.nix-packages = {
  url = "github:rizzonicola/nix-packages";
  inputs.nixpkgs.follows = "nixpkgs";
};
```

Then pass the packages as `specialArgs` under the name `per`:

```nix
outputs = { self, nixpkgs, nix-packages, ... }: {
  nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
    system = "x86_64-linux";
    specialArgs = {
      per = nix-packages.packages.x86_64-linux;
    };
    modules = [ ./configuration.nix ];
  };
};
```

In `configuration.nix`:

```nix
{ pkgs, per, ... }: {
  environment.systemPackages = [
    per.strata
    # per.some-other-app
  ];
}
```

## Binary cache

Successful main-branch builds are published to the public Cachix cache:

- Cache: [nxpkgs](https://app.cachix.org/cache/nxpkgs)
- Substituter: `https://nxpkgs.cachix.org`
- Public signing key: `nxpkgs.cachix.org-1:ys8VysodJiS7QRRvwJkiJqnhbF4Nw/Cli1dC+4Nza/I=`
- Pins retain the latest three revisions per package.

Add the cache once to your NixOS configuration:

```nix
{
  nix.settings = {
    substituters = [
      "https://nxpkgs.cachix.org"
      "https://cache.nixos.org/"
    ];
    trusted-public-keys = [
      "nxpkgs.cachix.org-1:ys8VysodJiS7QRRvwJkiJqnhbF4Nw/Cli1dC+4Nza/I="
    ];
  };
}
```

Public cache downloads do not require a Cachix account or token. The public signing key is safe to distribute; the write token is stored only as the GitHub Actions secret `CACHIX_AUTH_TOKEN`.

## Adding a package

### Local or binary-release package

Create `pkgs/<name>/package.nix` (lowercase name, letters, numbers and hyphens only), starting from `templates/binary-tarball.nix` or `templates/appimage.nix`. Graphical packages must install a `.desktop` entry and icons. See [AGENTS.md](AGENTS.md) for the full procedure.

### Trusted upstream flake

For a project that already maintains a Nix flake:

1. Add its input to `flake-inputs.json`, pinned to a stable release tag. Give the input a unique name. If the upstream flake has a compatible `nixpkgs` input, make it follow this repository's `nixpkgs` input.
2. Add `pkgs/<name>/flake-source.json` with the input name, GitHub repository, update track, system and package attribute.
3. Copy `templates/flake-package.nix` to `pkgs/<name>/package.nix`.
4. Run `nix flake update <input>` and `nix build .#<name>`.

The weekly updater follows GitHub's latest stable release for entries with `track: "github-release"`. It updates only the relevant input, builds the package, publishes it to Cachix, updates its three-revision pin and commits successful updates directly to `main`.

## Automation

- `update.yml` checks upstream releases weekly and bootstraps newly added upstream-flake declarations.
- `build.yml` evaluates the flake and builds only affected packages.
- Successful main-branch builds are uploaded to Cachix and pinned under the package name with `--keep-revisions 3`.
- Pull-request builds can read the public cache but do not publish to it.
- Failed updates are not committed. `fastflowlm` remains excluded from automatic updates by its `no-auto-update` marker.
