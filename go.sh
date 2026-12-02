#!/usr/bin/env bash
# One-command offline install. On the iMac, in Konsole, type:
#   bash /media/*/*/imac-linux/go.sh
set -e
SRC="$(cd "$(dirname "$0")" && pwd)"
DEST="$HOME/imac-linux"
if [ "$SRC" != "$DEST" ]; then
  echo "Copying kit to $DEST ..."
  rm -rf "$DEST"; cp -r "$SRC" "$DEST"
fi
cd "$DEST"
sudo IMACOS_OFFLINE="$DEST/offline/bundle" bash postinstall/imacos-revamp.sh
echo
read -r -p "All done. Press Enter to reboot (or Ctrl+C to stay)... " _
sudo reboot
