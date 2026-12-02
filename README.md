# iMacOS Linux — build kit for the Late 2012 27" iMac (iMac13,2)

A Debian 12 live/installable ISO with KDE Plasma styled like macOS, tuned for
a spinning hard disk, the NVIDIA Kepler GPU and an external 4K monitor on the
Thunderbolt port.

**Status of this kit:** every script passes `bash -n` and `shellcheck`, the
theme fetch was run against GitHub, and the display script was tested against
a simulated iMac + 4K monitor. The ISO itself has **not** been built or booted
by the author (the authoring environment could not reach Debian's mirrors), so
expect to fix a small thing or two on the first build. `scripts/preflight.sh`
checks every package name against the archive before the long build starts.

## 1. Design decisions

| Choice | Why |
|---|---|
| **Debian 12 "bookworm"** (security support to mid-2028) | Its archive still carries the NVIDIA 470 driver packaged for its own 6.1 kernel. 470 is the last driver branch for Kepler, and newer distros either dropped it or need community patches. |
| **NVIDIA 470 proprietary driver, X11** | Smooth compositing on two displays, tear-free output and H.264 hardware decoding (VDPAU). The 470 driver cannot run a Plasma Wayland session, so the image ships only the X11 session. |
| **KDE Plasma 5.27 LTS** | The only mainstream desktop with a real global menu bar, a native dock-style panel and Mac-style window buttons, all without extensions. 5.27 is the last long-term series built around X11. Idle RAM about 1–1.3 GB. |
| **WhiteSur themes** (Plasma, Aurorae, Kvantum, GTK, icons, cursors, SDDM) | The most complete macOS-style theme family; installed system-wide at pinned commits. The *opaque* Kvantum variant is used and blur is off, because blur is what costs GPU time at 1440p + 4K on 1 GB VRAM. |
| **Calamares installer** | Graphical install from the live session. |

**Exit plan.** In 2028, or earlier if the 470 driver stops building, remove the
`nvidia-tesla-470-*` packages and the system falls back to the open `nouveau`
driver, which supports Kepler well enough for desktop use.

## 2. What the hard-disk tuning does

- **zram swap** (40 % of RAM, zstd): swap never touches the disk; no swap partition needed.
- **BFQ I/O scheduler** + 1 MB read-ahead on rotational disks: the desktop stays responsive during big copies or updates.
- **preload**: learns which apps you use and reads them into RAM in the background, so launches after the first minutes are near-instant.
- **Baloo file indexing off**, Discover's update notifier off, no splash screen, empty session on login: nothing scans the disk at login.
- **Firefox cache in RAM**, `/tmp` in RAM, journal capped at 100 MB, `noatime,commit=60` on the root filesystem.
- **Native .deb apps** for everything in the default dock. Flatpaks are available but start slower from a hard disk, so they are optional.

Honest expectation: cold boot to desktop in roughly 45–70 s, first launch of
Firefox or LibreOffice 5–10 s, later launches 1–3 s. An SSD would still be the
single biggest upgrade; nothing here needs changing if you add one later.

## 3. Displays: built-in panel + 4K over Thunderbolt

**Hard limits of this hardware**

- The Thunderbolt 1 port carries **DisplayPort 1.1a**. That is enough for
  3840×2160 at **30 Hz**, or 2560×1440 at 60 Hz. **4K at 60 Hz is not possible**
  on this machine with any OS or driver.
- Apple only ever listed 2560×1600 as this model's external maximum. 4K at
  30 Hz normally works with the NVIDIA driver, but it depends on the monitor
  offering a 30 Hz mode; treat it as likely, not guaranteed.
- Connect with a **Mini DisplayPort → DisplayPort** cable. Mini DP → HDMI
  adapters are often limited to 1080p or 1440p. USB-C-only monitors will not
  work.
- X11 has one UI scale for the whole desktop. The iMac panel (109 ppi) and a
  27" 4K monitor (163 ppi) want different scales, so pick a compromise:

| Mode | External monitor | Result |
|---|---|---|
| `imac-displays sharp` | 3840×2160 @ 30 Hz, scale 1× | Maximum workspace. Text is small on a 27" 4K, fine on 32"+. Pointer motion at 30 Hz feels slower. |
| `imac-displays smooth` | 2560×1440 @ 60 Hz | Same pixel grid and refresh as the iMac. Smoothest; slightly soft on the 4K panel. **Best everyday choice for most people.** |
| `imac-displays hidpi` | 3840×2160 @ 30 Hz, scale 2× | Retina-style sharpness on the 4K; the iMac panel is rendered at 5120×2880 and scaled down. Heaviest on the GPU. Needs one re-login. |
| `imac-displays internal` | off | |

`imac-displays status` shows what was detected. The choice is saved and
re-applied at login. The three modes are also in the app launcher
("Displays: …"). Monitor position (left/right) is set in
`/etc/imacos/displays.conf`. If you never run the tool, KDE's own
*System Settings → Display* manages the layout.

If 3840×2160 does not appear in `status`, see
`/etc/X11/xorg.conf.d/20-imacos-nvidia.conf.example`.

Video: H.264 up to 4K decodes on the GPU. HEVC, VP9 and AV1 decode on the CPU;
1080p is fine, 4K YouTube (VP9/AV1) will drop frames. Use 1080p/1440p streams.

## 4. Build the ISO

**Apple Silicon Mac or other ARM computer:** it can build the ISO only by emulating x86, which is slow (hours) and may fail inside the container. Prefer an Intel/AMD Linux or Windows PC, or ask for the GitHub Actions variant.

Requirements: any machine with Docker (Linux, or Windows 10 with Docker Desktop
+ WSL2 — run the command from a WSL shell), about 20 GB free, 30–60 minutes.

```bash
tar xzf imacos-linux.tar.gz && cd imacos-linux
./build.sh
# result: out/imacos-linux-YYYYMMDD-amd64.iso  (about 3 GB)
```

`build.sh` starts a `debian:bookworm` container that installs `live-build`,
fetches the themes, runs the package preflight, and runs `lb build`.
On a Debian 12 machine you can skip Docker:
`sudo apt install live-build git rsync && scripts/fetch-themes.sh && sudo scripts/preflight.sh && sudo lb config && sudo lb build`.

If the build stops:
- **Preflight lists a missing package** → fix the name in `config/package-lists/`.
- **"NVIDIA 470 kernel module was not built"** → the dkms log is printed above the error; usually a kernel/driver mismatch after a Debian point release. Re-run a day later or report the log.

### Build without installing anything: GitHub Actions

1. Create a free GitHub account and a **public** new repository (public repos get free build minutes and artifact storage; the kit contains nothing private).
2. Upload everything in this folder to it, including the hidden `.github` folder. If `.github/workflows/build-iso.yml` is missing after the upload, use *Add file → Create new file*, type that path as the file name, and paste the file's contents.
3. Open the *Actions* tab → *Build iMacOS ISO* → *Run workflow*.
4. After about an hour, open the finished run and download the `imacos-linux-iso` artifact (a zip holding the ISO, roughly 3–4 GB). If the run fails, download `build-log` and send it to whoever is helping you.

## 5. Install on the iMac

1. **Back up first.** The simple install erases the whole 1 TB disk, including macOS and Windows. Before wiping macOS, make sure the last official macOS (Catalina) was installed at least once, since that is the only way this Mac receives firmware updates.
2. Write the ISO to a USB stick (4 GB+): balenaEtcher or Rufus in "DD" mode on Windows, or `sudo dd if=out/imacos-linux-*.iso of=/dev/sdX bs=4M status=progress` on Linux.
3. Use a wired keyboard, hold **Option (Alt)** at the chime, pick **EFI Boot**.
4. In the live desktop, check Wi-Fi, sound and the external monitor, then start **Install Debian** (Calamares).
5. Partitioning: *Erase disk*, ext4, **No swap** (zram replaces it).
6. Reboot. If the Mac does not start Linux by itself, hold Option once and pick *EFI Boot*.
7. First login applies the theme automatically. Then, optionally:
   - `imac-displays smooth` (or `sharp` / `hidpi`)
   - `imacos-keys mac` to make Cmd+C / Cmd+V / Cmd+T behave like on a Mac
   - `imacos-apps list`, then e.g. `imacos-apps install messaging`

Everyday shortcuts: **Cmd+Space** launcher (Spotlight-style), **Cmd+Up** or the
top-left corner for the window overview, traffic-light buttons on the left,
app menus in the top bar.

## 6. Apps

| Need | Installed | Optional (`imacos-apps install …`) |
|---|---|---|
| Browser | Firefox ESR | — |
| Office | LibreOffice Writer/Calc/Impress | OnlyOffice (`office`) for closer MS Office fidelity |
| Mail | Thunderbird | — |
| Media | mpv, Haruna, Elisa (music) | Spotify, VLC (`media`) |
| Messaging | — | Signal, Telegram, Discord, Slack, Zoom (`messaging`); WhatsApp and iMessage-free services via the browser |
| Creative | Krita, GIMP, Inkscape | Kdenlive, Darktable, Audacity (`creative`) |
| Files/PDF/images | Dolphin, Okular, Gwenview, Spectacle | — |
| App store | Discover (Debian + Flathub) | — |

No Linux equivalent exists for iMessage, FaceTime, Final Cut, Logic or the
Adobe suite; Microsoft 365 works in the browser.

## 6b. Mac-style touches (included)

- **Launchpad**: the first dock icon opens a full-screen app grid.
- **Mac text rendering**: grayscale anti-aliasing with light hinting.
- **Notifications** appear top-right.
- **Natural scrolling** is on for mice and trackpads.
- **Cmd shortcuts** (optional): `imacos-keys mac`.
- **Translucency** (optional): `imacos-effects blur on` gives a see-through menu bar, dock and windows. It is off by default because blur is the heaviest effect on the Kepler GPU, especially with the 4K monitor attached; `imacos-effects blur off` reverts.

Not possible or not included: dock icon magnification (the Plasma dock has none;
the separate `latte-dock` package adds it but is unmaintained and untested here),
Quick Look on the space bar, San Francisco fonts and Apple wallpapers (not
redistributable; Inter and the WhiteSur wallpapers are used instead).
`imacos-keys mac` also makes Cmd+C interrupt programs in terminals, because Cmd
becomes Ctrl; use Ctrl+Shift+C there.

## 7. Known limits and things to verify on first boot

- **Not yet build-tested** (see top). The Plasma layout script sets the dock to centred/auto-size; if the dock spans the full width or is not floating, right-click it → *Enter Edit Mode* and adjust once.
- **Firefox** does not export its menu to the global menu bar; most KDE, Qt and GTK apps do.
- **Wi-Fi** uses the proprietary Broadcom `wl` driver. If it is missing in the live session, use Ethernet; the build log says whether the module compiled.
- **Brightness** of the built-in panel: test the keys. If they do nothing, `nvidia-settings` or a kernel backlight option may be needed; this could not be verified without the hardware.
- **Fans**: `mbpfan` is included if Debian has it; check with `sensors` that fan speed rises under load.
- **FaceTime camera** needs a third-party driver and is not included. **Bluetooth** works without Apple's firmware patch but may be less reliable with some devices.
- **470 driver security**: NVIDIA no longer patches this branch; Debian carries it as-is. Acceptable for a home desktop, and the nouveau exit plan above removes it.
- **Hot-plugging** the monitor is handled by KDE in `sharp`/`smooth`; in `hidpi` run `imac-displays apply` after plugging in.

## 8. Layout of this kit

```
build.sh                          one-command Docker build
auto/                             live-build configuration
scripts/fetch-themes.sh           WhiteSur sources at pinned commits
scripts/preflight.sh              package-name check before building
config/package-lists/             what gets installed (90-optional is best-effort)
config/hooks/normal/              theme install, DKMS modules, service setup
config/includes.chroot/           files copied into the system:
  etc/sysctl.d, udev, zramswap    hard-disk tuning
  etc/xdg/                        Plasma defaults (theme, effects, indexing off)
  usr/share/plasma/look-and-feel/ top bar + dock layout
  usr/local/bin/imac-displays     dual-monitor modes
  usr/local/bin/imacos-*          first-login theming, apps, Mac keys, first boot
```

Theme sources: github.com/vinceliuice (WhiteSur-kde, -gtk-theme, -icon-theme,
-cursors), GPL-3.0.

## Alternative: revamp a stock Debian 12 KDE install (no custom ISO)

Install the official Debian 12 KDE live ISO, then:

```
sudo apt install -y git
git clone https://github.com/LohithKumar0510/imac-linux
cd imac-linux && sudo bash postinstall/imacos-revamp.sh
sudo reboot
```

The script enables non-free, installs the NVIDIA 470 Kepler driver, the WhiteSur
themes, the menu-bar/dock layout and the HDD tuning. Debian 12 is required:
Ubuntu has retired the 470 driver.

No internet on the iMac? See `offline/README.md` for building an offline bundle.
