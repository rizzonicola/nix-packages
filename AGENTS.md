# AI agent instructions: personal Nix packages repository

This flake provides personal packages for `x86_64-linux`. Packages live in `pkgs/<name>/package.nix` and are discovered automatically. Root flake inputs are declared literally in `flake.nix` and pinned in `flake.lock`. The weekly updater opens a pull request for each outdated local or binary-release package, and commits trusted upstream-flake updates directly to `main` after a successful build and cache publication.

There are three supported package types:

1. **Local Nix package**: maintain the derivation in `package.nix`.
2. **Upstream binary release**: fetch and package a Linux release archive or AppImage.
3. **Trusted upstream flake**: import a package derivation from an upstream flake without copying its build recipe.

## Task: add a local or binary-release package

1. If the asset link is missing, find it with `gh release view --repo OWNER/REPO --json tagName,assets` and choose the generic Linux x86_64 archive. Discard other architectures, macOS, Windows, .deb and .rpm. Use an AppImage only if there is nothing else (`templates/appimage.nix`).
2. Download the archive to /tmp and inspect it without executing it: `tar tf` or `unzip -l`, `file`, `readelf -d` or `patchelf --print-needed`.
3. Compute the hash with `nix store prefetch-file --json <URL>` and use the `hash` field.
4. Create `pkgs/<name>/package.nix` from the appropriate template. Use a literal version and `${finalAttrs.version}` in release URLs so nix-update can update it.
5. Build with `nix build .#<name> --print-build-logs`. Add only libraries confirmed missing by auto-patchelf.
6. Verify the executable, dynamic dependencies, desktop entry and icons. For graphical apps, validate the `.desktop` file and check that the application opens where a display server is available.
7. Run `nix run nixpkgs#nix-update -- --flake <name>` and `nix flake check --no-build`.
8. Only after successful verification, create the `add/<name>` branch, commit (`<name>: init <version>`), push it and open a pull request with `gh pr create`. CI builds only the affected package: follow it with `gh pr checks --watch`, fix and push again if it fails, then merge with `gh pr merge --squash --delete-branch`.

## Task: add a trusted upstream flake package

Use this route only when the upstream project maintains a flake and its package output is suitable for this repository. Do not copy the upstream derivation unless there is a specific reason to patch or replace it.

1. Inspect the upstream `flake.nix`, package output and `package.nix`. Confirm that the output supports `x86_64-linux`, identify the exact output attribute, inspect its license and build behavior, and select stable releases rather than development branches.
2. Add `pkgs/<name>/flake-source.json` with the following fields:

   ```json
   {
     "type": "flake",
     "input": "input-name",
     "repository": "OWNER/REPO",
     "track": "github-release",
     "attribute": "packages.x86_64-linux.default",
     "system": "x86_64-linux"
   }
   ```

   An optional `follows` object can map upstream inputs to root inputs. Use it only after confirming that the upstream derivation works with the exact root revisions. Otherwise preserve the upstream flake's own locked dependency graph; this is important when upstream requires a newer Rust or other compiler than the root Nixpkgs provides.
3. Copy `templates/flake-package.nix` to `pkgs/<name>/package.nix`.
4. Commit the new package files directly to `main`. The push-triggered updater adds or updates the literal input declaration in `flake.nix`, runs `nix flake update <input-name>`, builds the package and publishes it to Cachix.
5. Verify the package metadata and resulting derivation. The updater follows GitHub's latest stable release endpoint and does not silently follow a development branch or prerelease.

## Task: update or repair a package

1. Reproduce the problem with `nix build .#<name> --print-build-logs`. If it comes from CI, inspect the failing GitHub Actions job logs.
2. For binary-release packages, use `nix run nixpkgs#nix-update -- --flake <name>` (or update version and hash manually after inspecting the new asset).
3. For upstream-flake packages, update the corresponding release through `pkgs/<name>/flake-source.json`; the workflow updates the input declaration and lock file.
4. Rebuild the affected package and run `nix flake check --no-build`.
5. For local and binary-release packages, create the `fix/<name>` branch, commit, push, open a pull request and merge it once CI is green. For upstream-flake packages, commit and push directly to `main` after successful verification.

## CI and binary cache

- GitHub Actions builds on `x86_64-linux` and uses the public Cachix cache named `nxpkgs`.
- `CACHIX_AUTH_TOKEN` is a repository Actions secret with write access. Never print it, put it in a file, or expose it to untrusted pull-request code.
- The public signing key is `nxpkgs.cachix.org-1:ys8VysodJiS7QRRvwJkiJqnhbF4Nw/Cli1dC+4Nza/I=`.
- After a successful main-branch build, CI uploads the output and pins it under the package name with `--keep-revisions 3`. Each pin retains the latest three revisions and their runtime dependency closures.
- Pull-request builds may read the public cache but must not push or create pins.
- Cachix garbage collection is storage-limit driven. Expired/unpinned paths become eligible for collection; they are not necessarily deleted immediately.

## Rules

- x86_64-linux only. Do not invent URLs, hashes or licenses: if the license is unclear, use `lib.licenses.unfree` and report it.
- Do not download files during build phases. Network fetching belongs in Nix fetchers or locked flake inputs.
- Keep package metadata complete. For upstream-flake derivations, preserve upstream metadata and add `sourceProvenance` if missing.
- Electron apps often need `wrapGAppsHook3` and libraries such as gtk3, nss, alsa-lib and libxkbcommon.
- Archives with many files should be installed under `$out/opt/<name>` and exposed with `makeWrapper`.
- Stable package channels only. Never let a packaged app silently update to an unreleased build.
- Do not trust an upstream-declared binary cache automatically. Add external substituters only after verifying ownership and public signing key.
- Ask before modifying `flake.nix`, the workflows, or packages other than the one specified.
- `fastflowlm` is updated only by hand, following `pkgs/fastflowlm/README.md`; `pkgs/fastflowlm/no-auto-update` keeps the weekly updater away from it.
