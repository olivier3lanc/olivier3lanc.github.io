#!/usr/bin/env bash
# Run from the repository root.
# Downloads GitHub user-images used in .md files and points the files to the local copies.
set -uo pipefail

dest="assets/img"
pattern="https://user-images\.githubusercontent\.com/[^]\"') <>]+"
mkdir -p "$dest"
failed=0

urls=$(grep -rhoE "$pattern" --include='*.md' --exclude-dir=node_modules --exclude-dir=_site . | sort -u)
[ -n "$urls" ] || { echo "No matching URL found."; exit 0; }

while IFS= read -r url; do
  name="${url##*/}"
  name="${name%%\?*}"
  if ! curl -fsSL --retry 3 --max-time 60 -o "$dest/$name.part" "$url"; then
    echo "FAILED  $url"
    rm -f "$dest/$name.part"
    failed=$((failed + 1))
    continue
  fi
  mv "$dest/$name.part" "$dest/$name"

  # Replace only after a successful download
  escaped=$(printf '%s' "$url" | sed 's/[.[\*^$&|?]/\\&/g')
  grep -rlF --include='*.md' --exclude-dir=node_modules --exclude-dir=_site "$url" . |
    while IFS= read -r file; do
      sed -i.bak "s|$escaped|/$dest/$name|g" "$file" && rm "$file.bak"
    done
  echo "OK      $name"
done <<< "$urls"

echo "Done. Failed downloads: $failed"