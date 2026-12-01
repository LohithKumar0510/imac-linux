#!/usr/bin/env bash
# Runs inside a fresh, privileged debian:bookworm container (see ../build.sh).
set -euo pipefail
export DEBIAN_FRONTEND=noninteractive
# enable contrib / non-free so preflight sees the same archive as the image
if [ -f /etc/apt/sources.list.d/debian.sources ]; then
  sed -i 's/^Components: .*/Components: main contrib non-free non-free-firmware/' /etc/apt/sources.list.d/debian.sources
fi
apt-get update
apt-get install -y --no-install-recommends live-build git ca-certificates xz-utils rsync cpio curl

# Build on the container's own filesystem: bind mounts from Windows/macOS
# hosts cannot hold device nodes or Unix permissions.
mkdir -p /build
rsync -a --exclude out --exclude .git /work/ /build/
cd /build
scripts/fetch-themes.sh
scripts/preflight.sh
lb config
lb build
iso="$(find . -maxdepth 1 -name '*.iso' | head -1)"
[ -n "$iso" ] || { echo "E: build finished without an ISO - see build.log"; exit 1; }
mkdir -p /work/out
out="/work/out/imacos-linux-$(date +%Y%m%d)-amd64.iso"
cp "$iso" "$out"
cp build.log /work/out/ 2>/dev/null || true
echo "I: done -> $out"
