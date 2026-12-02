#!/usr/bin/env bash
# Build the offline bundle on a machine WITH internet (e.g. your MacBook Air).
# Needs Docker Desktop running.   Usage:   bash offline/make-bundle.sh
# Output: offline/bundle/{repo,themes-src}  (several GB)
set -euo pipefail
cd "$(dirname "$0")/.."
command -v docker >/dev/null || { echo "Docker is not installed or not on PATH. Install Docker Desktop and start it."; exit 1; }
docker info >/dev/null 2>&1 || { echo "Docker is installed but not running. Open Docker Desktop and wait for it to start."; exit 1; }
mkdir -p offline/bundle
docker run --rm --platform linux/amd64 \
  -v "$PWD/postinstall:/in:ro" -v "$PWD/offline/bundle:/out" \
  debian:bookworm bash -euo pipefail -c '
    # contrib / non-free / non-free-firmware, in whichever format the image uses
    for f in /etc/apt/sources.list /etc/apt/sources.list.d/*.sources; do
      [ -f "$f" ] || continue
      sed -Ei "/^(deb|URIs|Components)/ { /non-free-firmware/! { s/ main( |\$)/ main contrib non-free non-free-firmware\1/; s/^(Components:.*)\$/\1 contrib non-free non-free-firmware/ } }" "$f"
    done
    apt-get update
    apt-get install -y --no-install-recommends dpkg-dev git ca-certificates xz-utils

    mapfile -t REQ < <(grep -v "^#" /in/packages.required | tr -s " \n" "\n" | sed "/^\$/d")
    mapfile -t OPT < <(grep -v "^#" /in/packages.optional | tr -s " \n" "\n" | sed "/^\$/d")
    AVAIL=()
    for p in "${REQ[@]}"; do apt-cache show --no-all-versions "$p" >/dev/null 2>&1 || { echo "E: required package missing: $p"; exit 1; }; AVAIL+=("$p"); done
    for p in "${OPT[@]}"; do apt-cache show --no-all-versions "$p" >/dev/null 2>&1 && AVAIL+=("$p") || echo "I: optional package unavailable: $p"; done

    mkdir -p /out/repo
    rm -f /out/repo/*.deb
    # --download-only: fetch the packages and all dependencies, install nothing
    apt-get install -y --no-install-recommends --download-only \
      -o Dir::Cache::archives=/out/repo "${AVAIL[@]}"
    apt-get upgrade -y --download-only -o Dir::Cache::archives=/out/repo || true
    rm -rf /out/repo/partial /out/repo/lock
    cd /out/repo && dpkg-scanpackages --multiversion . /dev/null | gzip -9 > Packages.gz

    # WhiteSur theme sources at the same pinned commits as the online script
    rm -rf /out/themes-src; mkdir -p /out/themes-src /tmp/w
    declare -A PIN=(
      [WhiteSur-kde]=cf4df59ce91004f7ea39358b1b8ff917d5c329f7
      [WhiteSur-gtk-theme]=d5782652d412137e26fb8ff55b55a5572e4c6995
      [WhiteSur-icon-theme]=73d8040da51a9ed74e47c7366e7e9ff437601a5c
      [WhiteSur-cursors]=e190baf618ed95ee217d2fd45589bd309b37672b )
    for repo in "${!PIN[@]}"; do
      git init -q /tmp/w/$repo
      git -C /tmp/w/$repo remote add origin https://github.com/vinceliuice/$repo
      git -C /tmp/w/$repo fetch -q --depth 1 origin "${PIN[$repo]}"
      mkdir -p /out/themes-src/$repo
      if [ "$repo" = WhiteSur-gtk-theme ]; then git -C /tmp/w/$repo archive FETCH_HEAD release | tar -x -C /out/themes-src/$repo
      else git -C /tmp/w/$repo archive FETCH_HEAD | tar -x -C /out/themes-src/$repo; fi
    done
    echo; echo "Packages: $(ls /out/repo/*.deb | wc -l)   Size: $(du -sh /out | cut -f1)"
    ls /out/repo | grep -E "^(nvidia-tesla-470-kernel-dkms|plasma-desktop|linux-headers-amd64|broadcom-sta-dkms)_" || true
  '
echo
echo "Bundle ready: $PWD/offline/bundle"
echo "Copy the whole imac-linux folder (this bundle is inside it) to a USB stick."
