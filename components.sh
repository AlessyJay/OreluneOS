#!/bin/bash
# Makes the parts of OreluneOS that are drawn or compiled: components.sh OUTPUT_DIR SYSTEM_ROOT
# build.sh calls it. Compiled parts and wallpapers are kept in /var/tmp/orelune/parts until their source changes.
set -euo pipefail
export PATH=/usr/sbin:/usr/bin:/sbin:/bin # without Windows' folders, which WSL adds: cmake searches them all, half a minute each time
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
out=$1 root=$2 parts=/var/tmp/orelune/parts lib=/usr/lib/x86_64-linux-gnu
mkdir -p "$out" "$parts"
tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT

# --- Colours, bar and menu style, icons, wallpapers
mkdir -p "$out/usr/share/color-schemes" "$out/usr/share/plasma/desktoptheme/orelune"
python3 "$src/theme/colors.py" "$out/usr/share/color-schemes"
python3 "$src/theme/plasma-style.py" "$out/usr/share/plasma/desktoptheme/orelune"
mkdir -p "$out/usr/share/icons"; rm -rf "$out/usr/share/icons/orelune"
python3 "$src/theme/icons.py" "$root/usr/share/icons/breeze" "$out/usr/share/icons/orelune"
papers=$parts/wallpapers-$(sha256sum "$src/theme/wallpapers.py" | cut -c1-12)
if [ ! -f "$papers/done" ]; then
	rm -rf "$parts"/wallpapers-*; mkdir -p "$papers"
	python3 "$src/theme/wallpapers.py" "$papers"; touch "$papers/done"
fi
paint() { # PICTURE IMAGE PREVIEW
	convert "$1" -quality 93 "$2"
	convert "$1" -resize 480x270 -quality 88 "$3"
}
for day in "$papers"/*-day.png; do
	name=$(basename "$day" -day.png) paper=$out/usr/share/wallpapers/$name
	mkdir -p "$paper/contents"/{images,images_dark}
	paint "$day" "$paper/contents/images/3840x2160.jpg" "$paper/contents/screenshot.jpg" &
	paint "$papers/$name-night.png" "$paper/contents/images_dark/3840x2160.jpg" "$paper/contents/screenshot_dark.jpg" &
	echo "{ \"KPlugin\": { \"Id\": \"$name\", \"Name\": \"$name\", \"License\": \"GPL-3.0-or-later\", \"Authors\": [ { \"Name\": \"OreluneOS\" } ] } }" > "$paper/metadata.json"
done
for job in $(jobs -p); do wait "$job"; done

# --- Our own translations
for po in "$src"/po/*.po; do
	dir=$out/usr/share/locale/$(basename "$po" .po)/LC_MESSAGES
	mkdir -p "$dir"; msgfmt --check-format "$po" -o "$dir/orelune.mo"
done
for po in "$src"/po/kde/*/*.po; do # for parts of KDE that lack the language
	dir=$out/usr/share/locale/$(basename "$(dirname "$po")")/LC_MESSAGES
	mkdir -p "$dir"; msgfmt --check-format "$po" -o "$dir/$(basename "$po" .po).mo"
done
python3 "$src/theme/texts.py" "$src"

# --- Names for the apps that say what they are for
python3 "$src/theme/names.py" "$root" "$src/po" "$out/usr/local/share/applications"

# --- Login and lock screen
bash "$src/theme/login.sh" "$root" "$out"

# --- The menu before the system starts
grub=$out/boot/grub/themes/orelune
mkdir -p "$grub"; cp "$src/theme/grub/theme.txt" "$grub/"
# The night wallpaper, darker and out of focus, behind the list
convert "$papers/Orelune-night.png" -resize 1920x1080! -blur 0x14 -fill '#15161b' -colorize 45 -interlace none -quality 88 "$grub/background.jpg"
rsvg-convert -w 150 -h 150 "$src/art/logo.svg" -o "$tmp/logo.png"
convert -size 320x220 xc:none "$tmp/logo.png" -gravity north -composite -font "$root/usr/share/fonts/truetype/manrope/Manrope-SemiBold.ttf" \
	-pointsize 34 -fill '#f0f1f5' -gravity south -annotate +0+4 "$NAME" "PNG32:$grub/logo.png"
convert -size 80x40 xc:none -fill '#2e6be6' -draw 'roundrectangle 0,0 79,39 19,19' "$tmp/pill.png"
convert "$tmp/pill.png" -crop 20x40+0+0 +repage "PNG32:$grub/select_w.png"
convert "$tmp/pill.png" -crop 8x40+36+0 +repage "PNG32:$grub/select_c.png"
convert "$tmp/pill.png" -crop 20x40+60+0 +repage "PNG32:$grub/select_e.png"

# --- What programs without settings of their own follow, such as the sign-in screen
mkdir -p "$out/etc/xdg"
{ cat "$src/overlay/etc/xdg/kdeglobals"; echo; sed '/^\[General\]/,/^$/d; /^\[KDE\]/,/^$/d' "$out/usr/share/color-schemes/OreluneDark.colors"; } > "$out/etc/xdg/kdeglobals"

# --- The light and the dark theme: the same, but for their colours
for mode in Light:light Dark:dark; do
	theme=$out/usr/share/plasma/look-and-feel/org.orelune.${mode#*:}
	mkdir -p "$theme"; cp -r "$src/theme/global/." "$theme"
	mkdir -p "$theme/contents/previews" # what System Settings shows for it
	cp "$src/theme/preview-${mode#*:}.jpg" "$theme/contents/previews/fullscreenpreview.jpg"
	convert "$src/theme/preview-${mode#*:}.jpg" -resize 600x "$theme/contents/previews/preview.png"
	sed -i "s/@TITLE@/${mode%:*}/; s/@MODE@/${mode#*:}/" "$theme/metadata.json" "$theme/contents/defaults"
done

# --- The Control Centre, C++
{ cmake --fresh -S "$src/src/control" -B "$parts/control" -G Ninja -DCMAKE_BUILD_TYPE=Release && ninja -C "$parts/control"; } > "$parts/control.log" 2>&1 ||
	{ tail -40 "$parts/control.log" >&2; exit 1; }
install -Dsm644 "$parts/control/plasma/applets/org.orelune.control.so" "$out$lib/qt6/plugins/plasma/applets/org.orelune.control.so"

# --- The App Store, C++
{ cmake --fresh -S "$src/src/store" -B "$parts/store" -G Ninja -DCMAKE_BUILD_TYPE=Release && ninja -C "$parts/store" &&
	QT_QPA_PLATFORM=offscreen "$parts/store/store-test"; } > "$parts/store.log" 2>&1 || { tail -40 "$parts/store.log" >&2; exit 1; }
install -Dsm755 "$parts/store/orelune-store" "$out/usr/bin/orelune-store"

# --- Parts of KDE and of the installer, with our patches. Ubuntu's own copies step aside (package.sh), so its updates don't undo them.
# shortcut: these stay at the version they were built from until our next release, make one when Ubuntu updates KDE
patched() { # SOURCE_PACKAGE BINARY_PACKAGE PATCH TARGETS CMAKE_OPTIONS... ; folder= for one part of the source
	local source=$1 version patch=$src/patches/$3 targets=$4 dir
	version=$(dpkg-query --admindir="$root/var/lib/dpkg" -W -f '${source:Version}' "$2"); shift 4
	dir=$parts/$source-$(cat <(echo "$version $targets $*") "$patch" | sha256sum | cut -c1-12)
	if [ ! -f "$dir/done" ]; then
		echo "compiling $source $version"
		rm -rf "$parts/$source"-*; mkdir -p "$dir"
		(cd "$dir" && apt-get source -qq --only-source "$source=$version" > log 2>&1 && mv "$source"-*/ code &&
			patch -d code -p1 < "$patch" >> log && cmake -S "code/${folder:-.}" -B build -G Ninja -DCMAKE_BUILD_TYPE=Release -DBUILD_TESTING=OFF \
			-DKDE_INSTALL_USE_QT_SYS_PATHS=ON "$@" >> log 2>&1 && ninja -C build $targets >> log 2>&1) || { tail -40 "$dir/log" >&2; exit 1; }
		touch "$dir/done"
	fi
	built=$dir/build
}
take() { install -Dsm644 "$(find "$built" -name "$1" -type f | head -1)" "$out$2/$1"; }
patched breeze kde-style-breeze breeze-look.patch "breeze6 breezedecoration" -DBUILD_QT5=OFF -DBUILD_QT6=ON
take breeze6.so $lib/qt6/plugins/styles
take org.kde.breeze.so $lib/qt6/plugins/org.kde.kdecoration3
patched calamares calamares calamares-readable-disk-page.patch "calamaresui calamares_viewmodule_partition" -DWITH_QT6=ON -DWITH_PYBIND11=OFF -DBoost_PYTHON_VERSION=3.14
take "libcalamaresui.so.$(sed 's/-.*//' <<< "$(dpkg-query --admindir="$root/var/lib/dpkg" -W -f '${Version}' calamares)")" $lib
take libcalamares_viewmodule_partition.so $lib/calamares/modules/partition
# KDE's blur effect with a lens in it. KWin only loads it in exactly its own version: after an update of KWin the panels are solid until our next release
kwin=$(dpkg-query --admindir="$root/var/lib/dpkg" -W -f '${Version}' kwin-wayland)
[ "$(dpkg-query -W -f '${Version}' kwin-dev 2> /dev/null)" = "$kwin" ] || { echo "components.sh: the build environment needs kwin-dev $kwin" >&2; exit 1; }
folder=src/plugins/blur patched kwin kwin-wayland kwin-glass.patch orelune_glass
take orelune_glass.so $lib/qt6/plugins/kwin/effects/plugins
# Our own change between light and dark, for exactly this version too. Without it the change just has no animation
{ cmake --fresh -S "$src/src/phases" -B "$parts/phases" -G Ninja -DCMAKE_BUILD_TYPE=Release && ninja -C "$parts/phases"; } > "$parts/phases.log" 2>&1 || { tail -40 "$parts/phases.log" >&2; exit 1; }
built=$parts/phases take orelune_phases.so $lib/qt6/plugins/kwin/effects/plugins
