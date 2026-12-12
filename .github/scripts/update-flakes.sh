#!/usr/bin/env bash
# Add or update one trusted upstream flake input from its latest stable GitHub release.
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

python3 - "$config" "$input" "$target_url" <<'PY'
import json
import re
import sys
from pathlib import Path

config_path, input_name, target_url = sys.argv[1:]
config = json.loads(Path(config_path).read_text())
follows = config.get("follows", {})
path = Path("flake.nix")
text = path.read_text()

url_pattern = re.compile(
    rf'(?m)^([ \t]*){re.escape(input_name)}\.url\s*=\s*"[^"]*";[ \t]*$'
)
matches = list(url_pattern.finditer(text))

if len(matches) > 1:
    raise SystemExit(f"flake.nix declares {input_name}.url more than once")

if matches:
    text = url_pattern.sub(lambda m: f'{m.group(1)}{input_name}.url = "{target_url}";', text, count=1)
else:
    input_block = re.search(r'(?ms)^([ \t]*)inputs\s*=\s*\{\n(.*?)^([ \t]*)\};', text)
    if not input_block:
        raise SystemExit("Could not find the literal inputs = { ... }; block in flake.nix")
    indent = input_block.group(1) + "  "
    lines = [f'{indent}{input_name}.url = "{target_url}";']
    text = text[:input_block.start(3)] + "\n".join(lines) + "\n" + text[input_block.start(3):]

for child, target in follows.items():
    if not re.fullmatch(r"[A-Za-z0-9_-]+", child) or not re.fullmatch(r"[A-Za-z0-9_./-]+", target):
        raise SystemExit(f"Invalid follows mapping: {child} -> {target}")
    pattern = re.compile(
        rf'(?m)^([ \t]*){re.escape(input_name)}\.inputs\.{re.escape(child)}\.follows\s*=\s*"[^"]*";[ \t]*$'
    )
    count = len(list(pattern.finditer(text)))
    line = f'    {input_name}.inputs.{child}.follows = "{target}";'
    if count > 1:
        raise SystemExit(f"flake.nix declares {input_name}.inputs.{child}.follows more than once")
    if count == 1:
        text = pattern.sub(lambda m: f'{m.group(1)}{input_name}.inputs.{child}.follows = "{target}";', text, count=1)
    else:
        url_line = re.search(rf'(?m)^([ \t]*){re.escape(input_name)}\.url\s*=.*;$', text)
        if not url_line:
            raise SystemExit(f"Could not find generated {input_name}.url line")
        text = text[:url_line.end()] + "\n" + line + text[url_line.end():]

path.write_text(text)
PY

nix flake update "$input"
