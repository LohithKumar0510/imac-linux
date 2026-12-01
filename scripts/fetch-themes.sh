#!/usr/bin/env bash
# Fetch the WhiteSur theme sources at pinned commits into the image tree.
# Override a pin with e.g.  WHITESUR_KDE_REF=<sha> scripts/fetch-themes.sh
set -euo pipefail
cd "$(dirname "$0")/.."
DEST=config/includes.chroot/opt/imacos-themes-src
declare -A PIN=(
  [WhiteSur-kde]="${WHITESUR_KDE_REF:-cf4df59ce91004f7ea39358b1b8ff917d5c329f7}"
  [WhiteSur-gtk-theme]="${WHITESUR_GTK_REF:-d5782652d412137e26fb8ff55b55a5572e4c6995}"
  [WhiteSur-icon-theme]="${WHITESUR_ICON_REF:-73d8040da51a9ed74e47c7366e7e9ff437601a5c}"
  [WhiteSur-cursors]="${WHITESUR_CURSORS_REF:-e190baf618ed95ee217d2fd45589bd309b37672b}"
)
if [ -d "$DEST" ]; then
  echo "I: $DEST already exists - delete it to re-fetch"; exit 0
fi
work="$(mktemp -d)"   # scratch clones; left for the OS / container to discard
for repo in "${!PIN[@]}"; do
  echo "I: fetching $repo @ ${PIN[$repo]}"
  git init -q "$work/$repo"
  git -C "$work/$repo" remote add origin "https://github.com/vinceliuice/$repo"
  git -C "$work/$repo" fetch -q --depth 1 origin "${PIN[$repo]}"
  mkdir -p "$DEST/$repo"
  if [ "$repo" = WhiteSur-gtk-theme ]; then
    # only the prebuilt release tarballs are needed
    git -C "$work/$repo" archive FETCH_HEAD release | tar -x -C "$DEST/$repo"
  else
    git -C "$work/$repo" archive FETCH_HEAD | tar -x -C "$DEST/$repo"
  fi
done
echo "I: themes ready in $DEST"
