#!/bin/bash
# Makes the package with all our own parts, orelune-desktop: package.sh OVERLAY SYSTEM_ROOT OUTPUT_DIR
# The image installs it, and computers that have OreluneOS get newer ones of it from our update source (release.sh).
# Its files are taken out of OVERLAY. What is left there belongs to the live system and the installer, for build.sh to copy.
set -euo pipefail
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
ov=$1 root=$2 out=$3 name=orelune-desktop
version=$VERSION.$(date -u +%Y%m%d.%H%M) # every build is newer than the one before
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
pkg=$tmp/pkg; mkdir -p "$pkg/DEBIAN" "$tmp/debian"
rsync -a --remove-source-files --exclude='*calamares*' --exclude=/etc/{casper.conf,hostname,netplan,xdg/kscreenlockerrc} "$ov/" "$pkg/"

# Files that belong to a package of Ubuntu: its own copies step aside
cat "$root"/var/lib/dpkg/info/*.list | sort -u > "$tmp/theirs"
(cd "$pkg" && find . -path ./DEBIAN -prune -o ! -type d -printf '/%P\n' | sort | comm -12 - "$tmp/theirs") > "$tmp/aside"
(cd "$pkg" && find etc -type f -printf '/%p\n' | sort | comm -23 - "$tmp/aside") > "$pkg/DEBIAN/conffiles" # settings, kept when someone changed them
(cd "$pkg" && find . -path ./DEBIAN -prune -o -type f -printf '%P\0' | xargs -0 md5sum) > "$pkg/DEBIAN/md5sums"

# The libraries that our programs need. The effects need exactly the KWin they were built for. ">=" lets KWin's security
# updates through, and keeps computers with an older KWin on the effects that fit them, until they update it too
printf 'Source: orelune\n\nPackage: %s\nArchitecture: amd64\n' $name > "$tmp/debian/control"
libraries=$(cd "$tmp" && find pkg/usr/bin pkg/usr/lib -type f \( -name '*.so' -o -path '*/bin/*' \) -print0 | xargs -0 dpkg-shlibdeps -O 2> "$tmp/log" | sed -n 's/^shlibs:Depends=//p')
[ -n "$libraries" ] || { cat "$tmp/log" >&2; exit 1; }
kwin=$(dpkg-query --admindir="$root/var/lib/dpkg" -W -f '${Version}' kwin-wayland)
# Recommended: what we add to packages.list later arrives with the update, and what someone removed stays removed
others=$(sed 's/#.*//' "$src/packages.list" | xargs -n1 | grep -vE '^(casper|calamares.*)$' | paste -sd, | sed 's/,/, /g')
cat > "$pkg/DEBIAN/control" <<IN
Package: $name
Version: $version
Architecture: amd64
Maintainer: $NAME
Protected: yes
Section: metapackages
Priority: optional
Installed-Size: $(du -sk --exclude=DEBIAN "$pkg" | cut -f1)
Depends: $libraries, kwin-wayland (>= ${kwin%-*})
Recommends: $others
Description: $NAME itself
 The look, the App Store, the Control Center, restore points and the settings
 that make Ubuntu $NAME.
IN

# Whatever stepped aside for a file that we no longer have comes back
back='dpkg-divert --list | sed -n "s/^diversion of \(.*\) to .* by '$name'$/\1/p" | while read -r f; do
	[ -e "$f" ] || [ -L "$f" ] || dpkg-divert --package '$name' --rename --remove "$f"
done'
cat > "$pkg/DEBIAN/preinst" <<IN
#!/bin/sh
set -e
export LC_ALL=C
while read -r f; do
	dpkg-divert --package $name --rename --divert "\$f.ubuntu" --add "\$f" > /dev/null
done <<LIST
$(cat "$tmp/aside")
LIST
IN
cat > "$pkg/DEBIAN/postinst" <<IN
#!/bin/sh
set -e
export LC_ALL=C
[ "\$1" = configure ] || exit 0
$back
# Without a registered theme the boot screen, and with it the disk password prompt, is left out
update-alternatives --install /usr/share/plymouth/themes/default.plymouth default.plymouth /usr/share/plymouth/themes/orelune/orelune.plymouth 100 > /dev/null
if [ -z "\$2" ]; then
	systemctl enable orelune-settle; systemctl --global enable orelune-updates.timer
else # an update: the boot screen and the start menu are ours too
	update-initramfs -u
	[ ! -e /boot/grub/grub.cfg ] || update-grub
	[ ! -d /run/systemd/system ] || { systemctl daemon-reload; touch /run/reboot-required; } # the App Store then offers a restart
fi
IN
cat > "$pkg/DEBIAN/postrm" <<IN
#!/bin/sh
set -e
export LC_ALL=C
[ "\$1" = remove ] || exit 0
$back
IN
chmod 755 "$pkg/DEBIAN"/{preinst,postinst,postrm} "$pkg"
dpkg-deb --root-owner-group --build "$pkg" "$out/${name}_${version}_amd64.deb"
