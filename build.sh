#!/bin/bash
# Builds out/<name>-<version>-amd64.iso. Runs as root on Ubuntu 26.04; from Windows:
#   wsl -d Ubuntu-26.04 -u root -- ./build.sh
# The unbranded base system is reused until packages.list changes.
#   CLEAN=1 build.sh   rebuilds it: do this before a release, to get the latest security updates
set -euo pipefail
[ "$(id -u)" = 0 ] || { echo "build.sh: run as root" >&2; exit 1; }
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
work=/var/tmp/orelune
root=$work/root iso=$work/iso
label="$NAME $VERSION"
out=$src/out/${NAME,,}-$VERSION-amd64.iso
step() { echo "[$SECONDS s] $*"; }
mkdir -p "$work/debs" "$src/out"

# --- 1. Base system from Ubuntu's archive
pkgs=$(sed 's/#.*//' "$src/packages.list" | xargs | tr ' ' ,)
base=$work/base-$(echo "$SUITE $pkgs" | sha256sum | cut -c1-12).tar
if [ -n "${CLEAN:-}" ] || [ ! -f "$base" ]; then
	step "installing the base system"
	rm -f "$work"/base-*.tar
	comps="main restricted universe multiverse"
	mmdebstrap --variant=important --include="$pkgs" --aptopt='APT::Install-Recommends "false"' --dpkgopt=force-unsafe-io \
		--skip=essential/unlink --setup-hook='mkdir -p "$1/var/cache/apt/archives" "$1/etc/apt/preferences.d"' \
		--setup-hook="copy-in $src/overlay/etc/apt/preferences.d/mozilla-firefox /etc/apt/preferences.d" \
		--setup-hook="sync-in $work/debs /var/cache/apt/archives" \
		--customize-hook="sync-out /var/cache/apt/archives $work/debs" \
		"$SUITE" "$work/base.tmp.tar" \
		"deb $MIRROR $SUITE $comps" "deb $MIRROR $SUITE-updates $comps" \
		"deb http://security.ubuntu.com/ubuntu $SUITE-security $comps" \
		"deb [arch=amd64 signed-by=$src/overlay/etc/apt/keyrings/packages.mozilla.org.asc] https://packages.mozilla.org/apt mozilla main"
	mv "$work/base.tmp.tar" "$base"
fi

# --- 2. Our files on top
step "applying the overlay"
rm -rf "$root" "$iso" "$work/overlay"
mkdir -p "$root" "$iso"/{casper,.disk,boot/grub,EFI/boot}
tar -xf "$base" -C "$root" --numeric-owner

ov=$work/overlay
cp -r "$src/overlay" "$ov"
cp -r "$src/iso" "$work/iso-src"
find "$ov" -type d -exec chmod 755 {} + -o -type f -exec chmod 644 {} +
chmod 600 "$ov"/etc/netplan/*
chmod 755 "$ov"/usr/lib/orelune/* "$ov"/etc/grub.d/*
grep -rlE '@(NAME|VERSION|SUITE|UPDATES)@' "$ov" "$work/iso-src" | xargs sed -i "s/@NAME@/$NAME/g; s/@VERSION@/$VERSION/g; s/@SUITE@/$SUITE/g; s|@UPDATES@|$UPDATES|g"
"$src/components.sh" "$ov" "$root"
install -Dm644 "$src/art/logo.svg" "$ov/usr/share/icons/hicolor/scalable/apps/orelune.svg"
install -Dm644 "$src/art/logo.svg" "$ov/etc/calamares/branding/orelune/logo.svg"

# "Software sources" and "Additional drivers" look the distro up by its ID and crash when it is not listed
mkdir -p "$ov"/usr/share/{python-apt/templates,distro-info}
ln -s ubuntu.info "$ov/usr/share/python-apt/templates/orelune.info"
ln -s ubuntu.csv "$ov/usr/share/distro-info/orelune.csv"
# The boot screen and disk password prompt: KDE's theme under our name
themes=$ov/usr/share/plymouth/themes
mkdir -p "$themes"; cp -r "$root/usr/share/plymouth/themes/breeze" "$themes/orelune"
mv "$themes/orelune/breeze.plymouth" "$themes/orelune/orelune.plymouth"; mv "$themes/orelune/breeze.script" "$themes/orelune/orelune.script"
sed -i "s/^Name=.*/Name=$NAME/; s/breeze/orelune/g" "$themes/orelune/orelune.plymouth"
# Its question names the disk by a long number: ask in plain words, on the dark grey of our other screens
sed -i "s/^global.title.text = .*/global.title.text = \"$NAME\";/
	s/^palette.text.contrast = .*/palette.text.contrast = palette.text.normal;/
	s/^palette.background.\(top\|bottom\) = colors.black;/palette.background.\1.red = 0.082; palette.background.\1.green = 0.086; palette.background.\1.blue = 0.106;/
	s/^fun display_password_callback (prompt, bullets) {/&\n    if (prompt.SubString(0, 18) == \"Please unlock disk\") prompt = \"Enter your disk password\";/" "$themes/orelune/orelune.script"
[ "$(grep -cE '0.082|Enter your disk password|contrast = palette' "$themes/orelune/orelune.script")" = 4 ] || { echo "build.sh: KDE's boot screen has changed, adapt our edits" >&2; exit 1; }
for d in images images/16bit; do
	rsvg-convert -w 128 -h 128 "$src/art/logo.svg" -o "$themes/orelune/$d/plasma.logo.png"
	convert -size 280x40 xc:none -fill '#25262c' -stroke '#4a4c57' -strokewidth 1 -draw 'roundrectangle 1,1 278,38 19,19' "PNG32:$themes/orelune/$d/text-input.png"
	for i in $(seq 0 10 360); do # a turning arc in place of KDE's gear
		convert -size 32x32 xc:none -fill none -stroke '#f0f1f5' -strokewidth 3 -draw "arc 4,4 28,28 $i,$((i + 100))" "PNG32:$themes/orelune/$d/spinner/spinner$i.png"
	done
done

# Everything of ours is one package, the same that computers with OreluneOS get as an update. The rest is for the live system and the installer
[ -n "$UPDATES" ] || { echo "build.sh: no UPDATES in orelune.conf: this image never gets updates of our own parts" >&2; rm -f "$ov/etc/apt/sources.list.d/orelune.sources"; }
rm -f "$src"/out/orelune-desktop_*.deb "$root/etc/apt/sources.list" "$root"/etc/apt/sources.list.d/*.list
"$src/package.sh" "$ov" "$root" "$src/out"
cp "$src"/out/orelune-desktop_*.deb "$root/tmp/"
# Of the installer, too, KDE's own copy steps aside for the one with our changes. A plain ".ubuntu" ending keeps Qt from loading it
find "$ov/usr/lib" -name '*.so*' -printf '/usr/lib/%P\n' | while read -r f; do
	chroot "$root" dpkg-divert --local --rename --divert "$f.ubuntu" --add "$f" > /dev/null < /dev/null
done
cp -r --preserve=mode "$ov/." "$root/"
# Build-only settings: on a user's computer they would leave parts out of apps and risk files in a power cut
rm -f "$root/etc/apt/apt.conf.d/99mmdebstrap" "$root/etc/dpkg/dpkg.cfg.d/99mmdebstrap"

step "configuring"
cp --remove-destination /etc/resolv.conf "$root/etc/resolv.conf"
# The mounts live in this command's own namespace, so nothing stays mounted under $root afterwards
unshare --mount --pid --fork bash -euc '
	mount -t proc proc "$1/proc"; mount -t sysfs sys "$1/sys"; mount --rbind /dev "$1/dev"
	chroot "$1" bash -euc "
		export LC_ALL=C.UTF-8
		# Keep the full list: the installer picks the chosen language and region from it
		sed -i \"s/^# *en_US.UTF-8/en_US.UTF-8/\" /etc/locale.gen && locale-gen > /dev/null && update-locale LANG=en_US.UTF-8
		systemctl set-default graphical.target; systemctl enable sddm NetworkManager systemd-resolved bluetooth cups ufw
		dpkg -i /tmp/orelune-desktop_*.deb
		# Nothing from outside gets in, but what this computer asks for: finding printers and other devices still works
		sed -i s/^ENABLED=no/ENABLED=yes/ /etc/ufw/ufw.conf
		update-initramfs -c -k all
		# 62 MB of names, texts and icons: without them the App Store has nothing to show until it has loaded them itself
		flatpak update --system --appstream flathub
	"
' _ "$root" 2>&1 | grep -vE 'Created symlink|Removed|Synchronizing|Executing|^[(]Reading|^(Preparing|Unpacking|Selecting|Setting up|Processing) ' || true
ls "$root"/boot/initrd.img-* > /dev/null || { echo "build.sh: no initramfs was made" >&2; exit 1; }
[ -s "$root/var/lib/flatpak/appstream/flathub/x86_64/active/appstream.xml.gz" ] || { echo "build.sh: the list of apps at Flathub could not be loaded" >&2; exit 1; }
ln -sf ../run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
: > "$root/etc/machine-id"
rm -rf "$root"/var/lib/apt/lists/* "$root"/var/cache/apt/*.bin "$root"/tmp/* "$root"/var/log/*.log

# --- 3. The ISO: BIOS and UEFI, with Ubuntu's signed shim and GRUB for Secure Boot
step "compressing the system"
mksquashfs "$root" "$iso/casper/filesystem.squashfs" -noappend -comp zstd -Xcompression-level 15 -no-progress -quiet
du -sx --block-size=1 "$root" | cut -f1 > "$iso/casper/filesystem.size"
cp "$(ls -v "$root"/boot/vmlinuz-* | tail -1)" "$iso/casper/vmlinuz"
cp "$(ls -v "$root"/boot/initrd.img-* | tail -1)" "$iso/casper/initrd"
echo "$label - amd64 ($(date +%Y%m%d))" > "$iso/.disk/info"

step "making the ISO"
cp "$work/iso-src/grub.cfg" "$iso/boot/grub/grub.cfg"
cp -r "$root/boot/grub/themes" "$iso/boot/grub/"
cp -r "$root/usr/lib/grub/i386-pc" "$iso/boot/grub/"
mkdir -p "$iso/boot/grub/fonts" && cp "$root/usr/share/grub/unicode.pf2" "$iso/boot/grub/fonts/"
grub-mkimage -d "$root/usr/lib/grub/i386-pc" -O i386-pc-eltorito -p /boot/grub -o "$iso/boot/grub/i386-pc/eltorito.img" biosdisk iso9660
cp "$root/usr/lib/shim/shimx64.efi.signed.latest" "$iso/EFI/boot/bootx64.efi"
cp "$root/usr/lib/shim/mmx64.efi" "$iso/EFI/boot/mmx64.efi"
cp "$root/usr/lib/grub/x86_64-efi-signed/gcdx64.efi.signed" "$iso/EFI/boot/grubx64.efi"
rm -f "$work/efi.img"
mformat -C -i "$work/efi.img" -T 10240 ::
mcopy -s -i "$work/efi.img" "$iso/EFI" ::
(cd "$iso" && find . -type f ! -name md5sum.txt ! -path './boot/grub/i386-pc/eltorito.img' -print0 | xargs -0 -P8 md5sum > md5sum.txt)
xorriso -as mkisofs -quiet -r -V "$label" -o "$work/out.iso" \
	--grub2-mbr "$root/usr/lib/grub/i386-pc/boot_hybrid.img" --protective-msdos-label \
	-partition_cyl_align off -partition_offset 16 --mbr-force-bootable \
	-append_partition 2 0xef "$work/efi.img" -appended_part_as_gpt \
	-c /boot.catalog -b /boot/grub/i386-pc/eltorito.img -no-emul-boot -boot-load-size 4 -boot-info-table --grub2-boot-info \
	-eltorito-alt-boot -e '--interval:appended_partition_2:::' -no-emul-boot "$iso"
cp "$work/out.iso" "$out"
(cd "$src/out" && sha256sum "$(basename "$out")" > "$(basename "$out").sha256")
rm -rf "$work/iso-src"
step "done: $out ($(du -h "$out" | cut -f1))"
