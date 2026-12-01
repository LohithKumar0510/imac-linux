#!/usr/bin/env bash
# Build the iMacOS Linux ISO in a Debian 12 container.
# Needs: Docker (Linux, macOS, or Docker Desktop with WSL2 on Windows), ~20 GB free, internet.
#
# The iMac is an x86-64 machine, so the ISO must be built for amd64. On an
# Apple Silicon Mac (or any ARM host) Docker runs it through emulation: expect
# several hours instead of under one, and some risk of failure. A Linux/Intel
# machine, or the iMac itself running any Linux, builds it natively and fast.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p out
if [ "$(uname -m)" != "x86_64" ]; then
  echo "W: host is $(uname -m): building for amd64 under emulation (slow)." >&2
fi
docker run --rm --privileged --platform linux/amd64 \
  -v "$PWD":/work \
  debian:bookworm bash /work/scripts/container-build.sh
