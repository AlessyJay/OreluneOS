# Building OreluneOS

How the image is made and tested, and what is where. What OreluneOS is stands in the [README](README.md).

## Build and test

Both run as root on Ubuntu 26.04 and need about 30 GB of space. The tests also need hardware virtualization (`/dev/kvm`):

    sudo ./build.sh
    sudo ./test.sh

On Windows they run in WSL. `wsl --install -d Ubuntu-26.04` sets it up, and the commands become:

    wsl -d Ubuntu-26.04 -u root -- ./build.sh
    wsl -d Ubuntu-26.04 -u root -- ./test.sh

To click around in it, or to try installing it, open it in a window. It has an empty disk of its own, cannot touch the PC, and forgets
everything when closed. `try.sh` is made for WSL, where the PC's graphics card draws the window. Elsewhere, start the ISO in any program for virtual machines:

    wsl -d Ubuntu-26.04 -u root -- ./try.sh

The ISO lands in `out/`, screenshots and logs from the test in `out/test/`. Before a release, build with `CLEAN=1` in front of
`build.sh` (`sudo env CLEAN=1 ./build.sh`) so the image has the latest security updates.

A new build environment needs: `mmdebstrap dpkg-dev rsync gpg squashfs-tools xorriso mtools dosfstools grub-common grub-pc-bin grub-efi-amd64-bin
qemu-system-x86 qemu-system-gui qemu-utils ovmf imagemagick socat librsvg2-bin ntfs-3g python3 python3-numpy python3-pil cmake ninja-build g++ gettext
extra-cmake-modules qt6-declarative-dev libkf6config-dev libkf6coreaddons-dev libplasma-dev
kwin-dev libflatpak-dev libappstream-dev libappstreamqt-dev libpackagekitqt6-dev libkirigami-dev libkf6i18n-dev libkf6iconthemes-dev
libkf6dbusaddons-dev libkf6notifications-dev libkf6windowsystem-dev`, source entries (`Types: deb-src`) for
Ubuntu's archive, and `apt-get build-dep breeze calamares kwin`.

## Updates of our own parts

Ubuntu's and Firefox's updates come from Ubuntu and Mozilla. Ours are the package `orelune-desktop`, which every build makes in `out/`. Installed
computers look for it every day in our update source, a folder on the internet whose address stands in `orelune.conf`:

1. Once: `release.sh key` makes the key that signs the updates. Computers refuse everything that isn't signed with it.
2. For every release: build with `CLEAN=1`, run `test.sh`, then `release.sh`, and upload the folder `out/updates`.

A release is due when we have changed something, and when Ubuntu updates KDE: the glass and the change between light and dark only work with exactly
the KWin they were built for. Someone's own changes in our settings files stay. What we change in how the dock is laid out only reaches new users: for
others, KDE wants a script in `plasma/shells/org.kde.plasma.desktop/contents/updates/`.

## What is where

| Path | What it is |
| --- | --- |
| `orelune.conf` | Name, version, Ubuntu release. The only place the name and version are set |
| `packages.list` | Everything installed in the image |
| `overlay/` | Our files on top of the Ubuntu base: theme, installer, settings |
| `components.sh` | Makes everything drawn or compiled, called by `build.sh`. Compiled parts are reused until something in them changes |
| `package.sh` | Puts all our own parts into one package, `orelune-desktop`. The image installs it, and computers that have OreluneOS get newer ones as an update |
| `release.sh` | Puts that package into our update source and signs it |
| `src/control/` | The Control Center in the top bar (C++ and QML): network, Bluetooth, sound, brightness, look, and what protects the computer |
| `src/store/` | The App Store (C++ and QML): apps from Flathub and Ubuntu in one place, updates, going back. `words.json` holds what a search understands and which app stands in for which Windows or Mac program |
| `src/phases/` | The change between light and dark, which goes over the screen like the edge of the moon's phases (C++, a KWin effect) |
| `overlay/usr/share/kwin-wayland/effects/` | Windows rise and set when they open and close, and become a small waning moon when they are minimized (KWin effects in JavaScript and GLSL) |
| `overlay/usr/lib/orelune/restore-point` | Restore points: the system as it was before an update. Works on Btrfs, which the installer now uses by default |
| `overlay/usr/share/plasma/plasmoids/` | The moon menu, the app panel and the trash in the dock (QML) |
| `overlay/usr/lib/.../qml/org/orelune/login/` | How the login and lock screens look. Signing in and unlocking stay KDE's code |
| `theme/` | The look: `colors.py` colour schemes, `plasma-style.py` bar, dock and pop-ups, `apps.py` app and file icons, `symbols.py` line icons, `icons.py` folders and the icon theme, `names.py` plain names for the apps, `wallpapers.py`, `login.sh` login and lock screen, `texts.py` stops the build when a translation is missing, `grub/` start menu, `global/` the light and dark theme with the layout of bar and dock |
| `patches/` | Our changes to KDE's window style (rounder corners, round buttons), to its blur (the glass of bar, dock and menus) and to the installer (readable disk page) |
| `po/` | Thai and Japanese for our own parts. `po/kde/`: for parts of KDE that lack the language, such as the sign-in screen in Thai |
| `art/` | Logo, and the pictures of the README |
| `iso/` | Start menu of the ISO |

A colour is changed in `theme/colors.py`, which refuses combinations that are hard to read.

## "Works" means test.sh passed

A feature counts as working only after `test.sh` passed on the ISO that contains it. Each scenario boots the ISO, installs it,
restarts from the disk, logs in and checks the system, the firewall, light and dark, sound, Wi-Fi, sleep, the App Store, the app menu by opening Firefox, and at last goes back to a restore point:

| Scenario | What it installs |
| --- | --- |
| `uefi`, `bios` | On an empty disk, with UEFI and Secure Boot, and with BIOS |
| `encrypted` | With disk encryption, unlocked by password at start |
| `windows` | Beside Windows: shrinks its partition, then compares every file and the boot menu |
| `thai`, `japanese` | In that language, for Japanese with its typing helper |
| `nvidia` | NVIDIA's driver, for a pretend card. Only runs when named, because it downloads about 1 GB |

It all runs on virtual hardware, so these are **not known to work**:

- Real Wi-Fi, sound, Bluetooth and graphics chips, and sleep on a real laptop. NVIDIA's driver installs and Secure Boot accepts it,
  but no picture was ever drawn with it.
- A real Windows. The test disk only has its partitions and files. A partition locked with BitLocker, the default on many new
  PCs, was not tested.
- Languages other than English, Thai and Japanese. Installing without internet leaves other languages partly in English.
- Real printers, scanners, fingerprint readers, Thunderbolt devices and SIM cards. Their software is in the image and starts.
- The wording of our own Thai and Japanese translations in `po/`. No native speaker has read them.
- Video in every case. Once, in about seven tries on virtual hardware, a video played with a black picture. It could not
  be repeated, so watch for it on real computers.
- The blur, shadows and animations in `test.sh`: its machines have no graphics card, and KDE leaves those out there. Look at them with `try.sh`.
- The glass on weak or old graphics chips. How much it slows them down was not measured. It can be switched off in the Control Center.
- Apps from the App Store, beyond the few that were tried. There are more than 3,400, made by other people.
- The screen reader in daily use. It starts and speaks English, but nobody who depends on one has tried it.
