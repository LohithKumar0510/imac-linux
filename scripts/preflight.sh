#!/usr/bin/env bash
# Check every package in config/package-lists against the Debian archive
# before the long build starts. Missing packages in 90-optional are dropped;
# anything else missing stops the build with a clear list.
# Must run on Debian bookworm with contrib/non-free enabled (build.sh does this).
set -euo pipefail
cd "$(dirname "$0")/.."
exists() { apt-cache show "$1" 2>/dev/null | grep -q '^Package:'; }
missing=()
for list in config/package-lists/*.list.chroot; do
  keep=()
  while IFS= read -r line; do
    pkg="${line%%#*}"; pkg="${pkg//[[:space:]]/}"
    if [ -z "$pkg" ]; then keep+=("$line"); continue; fi
    if exists "$pkg"; then keep+=("$line")
    elif [[ "$list" == *90-optional* ]]; then echo "W: optional package not in archive, dropped: $pkg"
    else missing+=("$pkg ($(basename "$list"))"); keep+=("$line"); fi
  done < "$list"
  printf '%s\n' "${keep[@]}" > "$list"
done
if [ "${#missing[@]}" -gt 0 ]; then
  echo "E: these required packages are not in the archive:"; printf '   %s\n' "${missing[@]}"
  echo "   Fix or remove them in config/package-lists/ and re-run."
  exit 1
fi
echo "I: all required packages found"
