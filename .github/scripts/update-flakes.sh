#!/usr/bin/env bash
# Update a trusted upstream flake input to its latest stable GitHub release.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"

pkg=${1:?Usage: update-flakes.sh <package>}
[[ "$pkg" =~ ^[a-z0-9-]+$ ]] || {
  echo "Invalid package name: $pkg" >&2
  exit 2
}

config="pkgs/$pkg/flake-source.json"
[[ -f "$config" ]] || {
  echo "Missing flake source metadata: $config" >&2
  exit 2
}

input=$(jq -er '.input' "$config")
repository=$(jq -er '.repository' "$config")
track=$(jq -r '.track // "github-release"' "$config")
[[ "$input" =~ ^[A-Za-z0-9_-]+$ ]] || { echo "Invalid flake input name: $input" >&2; exit 2; }
[[ "$repository" =~ ^[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+$ ]] || { echo "Invalid GitHub repository: $repository" >&2; exit 2; }

case "$track" in
  github-release)
    latest=$(gh api "repos/$repository/releases/latest" --jq '.tag_name')
    ;;
  *)
    echo "$pkg: unsupported update track '$track'" >&2
    exit 2
    ;;
esac

target_url="github:$repository/$latest"
current_url=$(jq -er --arg input "$input" '.[$input].url // empty' flake-inputs.json)

if [[ "$current_url" != "$target_url" ]]; then
  tmp=$(mktemp)
  jq --arg input "$input" --arg url "$target_url" '.[$input].url = $url' \
    flake-inputs.json > "$tmp"
  mv "$tmp" flake-inputs.json
  echo "$pkg: updated $input to $target_url"
fi

nix flake update "$input"
