#!/bin/sh
# Runs inside the new system: downloads what the chosen language still needs (system translations, spelling, input
# method, Firefox). KDE's own translations are already in the image.
. /etc/default/locale
export DEBIAN_FRONTEND=noninteractive
language=${LANG%%.*}
apt-get update || exit 1
apt-get install -y $(check-language-support -l "$language")
full=$(echo "$language" | tr 'A-Z_' 'a-z-')
apt-get install -y "firefox-l10n-$full" || apt-get install -y "firefox-l10n-${full%-*}" || true
# Japanese, Chinese and Korean need a typing helper, and KDE starts one only when its window manager is told which.
# In people's own settings (and those of people added later), because /etc/xdg/kwinrc belongs to our updates
for helper in fcitx5-wayland-launcher org.freedesktop.IBus.Panel.Wayland.Gtk3; do
	desktop=/usr/share/applications/$helper.desktop
	[ -f "$desktop" ] || continue
	for home in /etc/skel /home/*; do
		mkdir -p "$home/.config"
		kwriteconfig6 --file "$home/.config/kwinrc" --group Wayland --key InputMethod "$desktop"
		chown -R --reference="$home" "$home/.config"
	done
	break
done
apt-get clean
