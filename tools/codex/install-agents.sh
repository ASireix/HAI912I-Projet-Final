#!/usr/bin/env bash
set -euo pipefail

script_dir=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)
repo_root=$(cd -- "$script_dir/../.." && pwd)
destination="$repo_root/.codex/agents"

mkdir -p -- "$destination"
for source_file in "$script_dir"/agents/*.toml; do
  target="$destination/${source_file##*/}"
  if [[ -e "$target" || -L "$target" ]]; then
    if ! cmp -s -- "$source_file" "$target"; then
      printf 'Config locale différente, à comparer avec %s\n' "$source_file" >&2
      exit 1
    fi
  fi
done

for source_file in "$script_dir"/agents/*.toml; do
  target="$destination/${source_file##*/}"
  if [[ ! -e "$target" ]]; then
    cp -- "$source_file" "$target"
  fi
done

printf 'Agents installés dans %s\n' "$destination"
