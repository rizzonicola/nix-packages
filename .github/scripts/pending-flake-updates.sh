#!/usr/bin/env bash
# Print a compact JSON array of upstream-flake packages that need an update.
set -euo pipefail

root=$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
cd "$root"

pending=()
for config in pkgs/*/flake-source.json; do
  [[ -f "$config" ]] || continue
  pkg=$(basename "$(dirname "$config")")
  input=$(jq -er '.input' "$config")
  repository=$(jq -er '.repository' "$config")
  track=$(jq -r '.track // "github-release"' "$config")

  case "$track" in
    github-release)
      latest=$(gh api "repos/$repository/releases/latest" --jq '.tag_name') || {
        echo "$pkg: unable to read latest stable release from $repository" >&2
        exit 1
      }
      ;;
    *)
      echo "$pkg: unsupported update track '$track'" >&2
      exit 1
      ;;
  esac

  target_url="github:$repository/$latest"
  current_url=$(jq -r --arg input "$input" '.[$input].url // empty' flake-inputs.json)
  locked_ref=$(jq -r --arg input "$input" '.nodes[$input].original.ref // empty' flake.lock)
  locked_rev=$(jq -r --arg input "$input" '.nodes[$input].locked.rev // empty' flake.lock)

  if [[ "$current_url" != "$target_url" || "$locked_ref" != "$latest" || -z "$locked_rev" ]]; then
    echo "$pkg: update required ($current_url -> $target_url)" >&2
    pending+=("$pkg")
  else
    echo "$pkg: $latest already locked" >&2
  fi
done

printf '%s\n' "${pending[@]}" | jq -R . | jq -s -c .
