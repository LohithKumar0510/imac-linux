# Offline install (no internet on the iMac)

1. On a computer with internet and Docker Desktop (e.g. your MacBook Air):
   `bash offline/make-bundle.sh`   (several GB; takes a while)
2. Copy the whole `imac-linux` folder to a USB stick (use a stick formatted ext4/exFAT with room for ~5 GB).
3. On the iMac (Debian 12 installed), plug in the stick, copy the folder to your home
   directory (`cp -r /media/$USER/<stick>/imac-linux ~/`), then:
   `cd ~/imac-linux && sudo IMACOS_OFFLINE="$PWD/offline/bundle" bash postinstall/imacos-revamp.sh`
   (the path must not contain spaces)
4. Reboot.
