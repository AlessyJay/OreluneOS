#!/bin/bash
# Installs the ISO in QEMU virtual machines, restarts from the disk and logs in, checking each stage.
# Runs as root on Ubuntu 26.04; from Windows:
#   wsl -d Ubuntu-26.04 -u root -- ./test.sh              all scenarios except nvidia
#   wsl -d Ubuntu-26.04 -u root -- ./test.sh encrypted    one scenario:
# uefi       UEFI with Secure Boot, empty disk       bios      BIOS, empty disk
# encrypted  the same with disk encryption           thai, japanese   installed in that language
# windows    beside Windows, on a disk laid out the way Windows does it (no real Windows)
# nvidia     uefi, then installs NVIDIA's driver for a pretend card (downloads about 1 GB)
# Every scenario also checks sound, sleep and Wi-Fi, on virtual hardware: that says nothing about real chips.
# Each also updates our own parts from an update source of its own, and at the end goes back to a restore point, which takes a third start.
# Screenshots and logs: out/test/. The checks reach the machine as systemd credentials through the virtual
# firmware (SMBIOS), so the image tested is exactly the image people get.
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
if [ $# = 0 ]; then
	r=0 # shortcut: two at a time, 3 GB each, so a PC with 32 GB stays usable
	for pair in "uefi bios" "encrypted windows" "thai japanese"; do
		pids=(); for s in $pair; do "$0" "$s" & pids+=($!); done
		for p in "${pids[@]}"; do wait "$p" || r=1; done
	done
	[ $r = 0 ] && echo "ALL PASSED" || echo "SOMETHING FAILED"
	exit $r
fi
sc=$1
case $sc in uefi | bios | encrypted | windows | thai | japanese | nvidia) ;; *) echo "test.sh: unknown scenario $sc" >&2; exit 1 ;; esac
iso=$src/out/${NAME,,}-$VERSION-amd64.iso
shots=$src/out/test; mkdir -p "$shots"
w=$(mktemp -d "/var/tmp/orelune-test-$sc.XXXX")
web=; trap 'kill $(cat "$w/pid" 2> /dev/null) $web 2> /dev/null || true; rm -rf "${w:?}"' EXIT
echo "[$sc] testing $(basename "$iso") built $(date -r "$iso" '+%F %T')"

# Runs inside the machine as root, in the live system and again in the installed one
checks() { cat <<'IN'
exec 2> /dev/null
echo # the boot menu leaves the serial line half written
check() { local n=$1; shift; if "$@" > /dev/null; then echo "ORELUNE pass: $n"; else echo "ORELUNE FAIL: $n"; fi; }
await() { local i; for i in $(seq 90); do "$@" > /dev/null && return; sleep 1; done; false; }
user() { runuser -u "$1" -- env XDG_RUNTIME_DIR="/run/user/$(id -u "$1")" "${@:2}"; }
[ -d /cdrom/casper ] && live=1 || live=
if [ -z "$live" ]; then
	await pgrep -f sddm-greeter; sleep 4
	echo "ORELUNE login after $(cut -d. -f1 /proc/uptime) s"
fi
if [ -e /home/went-back ]; then
	check "going back took away what came after the restore point" [ ! -e /etc/after-the-point ]
	check "people's own files stayed" grep -q mine /home/went-back
	check "the system it went back to is the usual one from now on" sh -c "findmnt -no SOURCE / | grep -qF '[/@]'"
	check "our own update was undone with it" [ "$(dpkg-query -W -f '${Version}' orelune-desktop)" = "$(cat /home/version)" ]
	check "and that step can be undone" grep -q "^# .*_back$" /boot/grub/restore-points.cfg
	check "no failed services" [ -z "$(systemctl --failed --no-legend --plain)" ]
	echo "ORELUNE checked"; exit
fi
await pgrep -x plasmashell
[ -z "$live" ] || await pgrep -x calamares
echo "ORELUNE desktop after $(cut -d. -f1 /proc/uptime) s, using $(free -m | awk '/Mem:/{print $3}') MiB of memory"
. /etc/os-release
check "the system calls itself $WANT" [ "$NAME" = "$WANT" ]
check "the Plasma desktop is running" pgrep -x plasmashell
check "networking is up" nm-online -q -t 20
check "no failed services" [ -z "$(systemctl --failed --no-legend --plain)" ]
systemctl --failed --no-legend --plain
[ -d /sys/firmware/efi ] && check "Secure Boot is on" sh -c "mokutil --sb-state | grep -q enabled"
if [ -n "$live" ]; then
	check "the installer is open" pgrep -x calamares
	check "the screen never locks here, where nobody knows a password" grep -q "^Autolock=false" /etc/xdg/kscreenlockerrc
	sleep 8; echo "ORELUNE checked"
	until grep -q calamares-root /proc/mounts; do sleep 1; done; echo "ORELUNE installing"
	while grep -q calamares-root /proc/mounts; do sleep 1; done
	sync; sleep 3; echo "ORELUNE installer finished"
	exit
fi
check "the screen locks by itself again" [ ! -e /etc/xdg/kscreenlockerrc ]
check "the installer removed itself" sh -c "! command -v calamares && [ ! -e /etc/calamares ]"
check "the live session's password-free sudo is gone" sh -c "! grep -rq NOPASSWD /etc/sudoers.d"
check "security updates come from Ubuntu's security archive" sh -c "apt-config dump | grep -q 'Allowed-Origins.*Ubuntu:.*-security'"
check "apps install with their recommended parts" sh -c "apt-config dump APT::Install-Recommends | grep -qE '\"(1|true)\"'"
check "Firefox is Mozilla's own, not the snap launcher" sh -c "[ -x /usr/lib/firefox/firefox ] && ! dpkg-query -W firefox | grep -q snap"
check "software comes only from Ubuntu and Mozilla" sh -c "! grep -rhE '^(URIs:|deb )' /etc/apt/sources.list.d --exclude=orelune.sources | grep -vE '//[a-z.]*[.]ubuntu[.]com/|//packages[.]mozilla[.]org/'"
check "Flathub is set up" sh -c "flatpak remotes --columns=name,url | grep -q 'flathub.*https://dl.flathub.org/'"
check "an update would first keep a restore point" sh -c "/usr/lib/orelune/restore-point create update && grep -q '^# .*_update$' /boot/grub/restore-points.cfg"
check "a restore point can be made by hand" sh -c "/usr/lib/orelune/restore-point create hand && grep -q '^# .*_hand$' /boot/grub/restore-points.cfg"
point=$(sed -n 's/^# \(.*_hand\)$/\1/p' /boot/grub/restore-points.cfg)
check "AppArmor is on, with its profiles" sh -c '[ "$(grep -c "(enforce)" /sys/kernel/security/apparmor/profiles)" -gt 20 ]'
check "the boot screen is ours" sh -c "lsinitramfs /boot/initrd.img | grep -q orelune.script"
check "the start menu has our look" grep -q "^set theme=.*orelune/theme.txt" /boot/grub/grub.cfg
check "updates leave our own parts alone" sh -c "for f in /usr/lib/x86_64-linux-gnu/qt6/plugins/styles/breeze6.so /usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen/MainBlock.qml; do dpkg-divert --truename \$f | grep -q ubuntu || exit 1; done"
check "the login screen is ours and loads" sh -c "journalctl -b | grep -q 'Loading file:///usr/share/sddm/themes/orelune/Main.qml' && ! journalctl -b | grep -iE 'sddm.*(fallback to|embedded theme|is not a type)'"
journalctl -b | grep -iE 'sddm.*(fallback to|embedded theme|is not a type)' | head -5
check "the firewall is on" sh -c "ufw status | grep -q 'Status: active' && iptables -S INPUT | grep -q 'P INPUT DROP'"
check "printers in the network are still found" sh -c "iptables -S ufw-before-input | grep -q 'dport 5353.*ACCEPT'"
desktop() { user "$(id -un 1000)" env DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus WAYLAND_DISPLAY=wayland-0 XDG_CONFIG_DIRS=/etc/xdg "$@"; }
paper() { grep -A9 '^\[Colors:Window\]' "/home/$(id -un 1000)/.config/kdeglobals" | sed -n 's/^BackgroundNormal=//p' | head -1; }
check "it starts dark" [ "$(paper)" = 30,31,36 ]
desktop plasma-apply-lookandfeel --apply org.orelune.light > /dev/null; sleep 3
check "it switches to light" [ "$(paper)" = 246,247,250 ]
echo "ORELUNE light"; sleep 4
desktop plasma-apply-lookandfeel --apply org.orelune.dark > /dev/null; sleep 3
check "it switches back to dark" [ "$(paper)" = 30,31,36 ]
check "our own parts are in the bar and the dock" sh -c "for p in system control launcher trash; do grep -q org.orelune.\$p /home/*/.config/plasma-org.kde.plasma.desktop-appletsrc || exit 1; done"
desktop gdbus call --session --dest org.kde.plasmashell --object-path /PlasmaShell --method org.kde.PlasmaShell.evaluateScript \
	'panels().forEach(p => p.widgets("org.orelune.control").forEach(w => { w.globalShortcut = "Meta+F9" }))' > /dev/null
echo "ORELUNE waiting for a colour"
await grep -q "^AccentColor=224,69,123" "/home/$(id -un 1000)/.config/kdeglobals"; check "the Control Center changes the colour" grep -q "^AccentColor=224,69,123" "/home/$(id -un 1000)/.config/kdeglobals"; sleep 7
glass() { desktop busctl --user call org.kde.KWin /Effects org.kde.kwin.Effects isEffectLoaded s orelune_glass | grep -q true; }
check "the panels are glass" glass
# KWin doesn't animate without a graphics card, so this machine only shows that they are there
known() { for e in orelune_rise orelune_wane orelune_phases; do desktop busctl --user get-property org.kde.KWin /Effects org.kde.kwin.Effects listOfEffects | grep -q "\"$e\"" || return; done; }
check "our animations are there" known
check "it looks for updates every day" desktop systemctl --user is-active orelune-updates.timer
took() { local t=$(date +%s%N); desktop orelune-store --list dolphin > /dev/null; echo "$((($(date +%s%N) - t) / 1000000 - 6000)) ms"; } # --list waits 6 s for the popularity
echo "ORELUNE the App Store loads in $(took), the second time in $(took)"
finds() { desktop orelune-store --list "$1" | head -5 | grep -qi "$2"; }
check "the App Store finds apps from Flathub" finds spotify com.spotify.Client
check "the App Store finds apps from Ubuntu" finds dolphin dolphin
check "Steam comes from Flathub: Ubuntu's can't install here" finds steam "com.valvesoftware.Steam.*Flathub$"
check "game controllers are allowed" [ -e /usr/lib/udev/rules.d/60-steam-input.rules ]
desktop systemd-run --user --quiet --collect orelune-store --search photoshop; sleep 9; echo "ORELUNE store"; sleep 4
check "the App Store stays open" pgrep -x orelune-store; pkill -x orelune-store
check "our own parts report no errors" sh -c "! journalctl -b | grep -E '[Oo]relune[^ ]*[.]qml.*(Error|not defined|Cannot|Unable)'"
check "the driver screen opens" sh -c "QT_QPA_PLATFORM=offscreen timeout 8 software-properties-qt --open-tab=4; [ \$? = 124 ]"
for t in image/jpeg=gwenview image/heif=gwenview application/pdf=okular video/mp4=haruna audio/mpeg=elisa application/zip=ark \
	text/plain=kate application/vnd.openxmlformats-officedocument.wordprocessingml.document=libreoffice-writer \
	application/vnd.openxmlformats-officedocument.spreadsheetml.sheet=libreoffice-calc \
	application/vnd.openxmlformats-officedocument.presentationml.presentation=libreoffice-impress; do
	check "${t%=*} opens in ${t#*=}" sh -c "runuser -u $(id -un 1000) -- env XDG_CURRENT_DESKTOP=KDE gio mime ${t%=*} | head -1 | grep -qi ${t#*=}"
done
check "printer drivers are listed" sh -c "lpinfo -m > /tmp/drivers; for d in hpcups gutenprint brlaser splix; do grep -q \$d /tmp/drivers || exit 1; done"
check "a finger can unlock the screen" sh -c "grep -q pam_fprintd /usr/lib/pam.d/kde-fingerprint && ls /usr/lib/*/security/pam_fprintd.so"
check "other apps can open links" sh -c "command -v xdg-open"
check "the desktop uses the chosen language" sh -c ". /etc/default/locale; tr '\0' '\n' < /proc/\$(pgrep -x plasmashell | head -1)/environ | grep -qx LANG=\$LANG"
case $SCENARIO in
encrypted) check "the disk is encrypted" sh -c "lsblk -srno FSTYPE \$(findmnt -nvo SOURCE /) | grep -q crypto_LUKS" ;;
thai)
	check "the system language is Thai" grep -q '^LANG="\?th_TH' /etc/default/locale
	check "system tools speak Thai" sh -c '[ "$(LC_ALL=th_TH.UTF-8 dpkg --help)" != "$(LC_ALL=C dpkg --help)" ]'
	check "the Thai keyboard is set up" grep -q 'XKBLAYOUT=.*th' /etc/default/keyboard
	check "Firefox has Thai" dpkg-query -W firefox-l10n-th ;;
japanese)
	check "the system language is Japanese" grep -q '^LANG="\?ja_JP' /etc/default/locale
	check "Firefox has Japanese" dpkg-query -W firefox-l10n-ja
	await pgrep -x ibus-daemon; sleep 3
	check "the Japanese typing helper runs" pgrep -x ibus-daemon
	check "it knows Japanese" sh -c "runuser -u $(id -un 1000) -- env XDG_RUNTIME_DIR=/run/user/1000 DBUS_SESSION_BUS_ADDRESS=unix:path=/run/user/1000/bus gsettings get org.freedesktop.ibus.general preload-engines | grep -q mozc" ;;
windows)
	m=$(mktemp -d); mount -t ntfs3 -o ro /dev/vda3 $m
	check "every file on the Windows partition is unchanged" sh -c "cd $m && sha256sum -c .sums"
	umount $m; m=/boot/efi/EFI/Microsoft/Boot
	check "Windows' own boot file is unchanged" cmp $m/bootmgfw.efi $m/copy.efi
	check "Windows is in the boot menu" grep -q "Windows Boot Manager" /boot/grub/grub.cfg ;;
esac

# A newer version of our own parts, from an update source that only this test knows. It comes the way it does on every computer: with the daily updates
version() { dpkg-query -W -f '${Version}' orelune-desktop; }
version > /home/version
check "our own parts are as we made them" [ -z "$(dpkg --verify orelune-desktop)" ]
check "nobody removes them by accident" sh -c "! apt-get remove -y orelune-desktop"
mkdir /tmp/aside; mv /etc/apt/sources.list.d/* /tmp/aside/ # what Ubuntu has new would take minutes
curl -sf http://10.0.2.2:$PORT/key.asc > /etc/apt/keyrings/test.asc
daily() { # KEY
	printf 'Types: deb\nURIs: http://10.0.2.2:%s/%s\nSuites: ./\nSigned-By: /etc/apt/keyrings/%s\n' $PORT $VERSION_CODENAME $1 > /etc/apt/sources.list.d/test.sources
	rm -f /var/lib/apt/periodic/*; systemctl start apt-daily; systemctl start apt-daily-upgrade
}
daily packages.mozilla.org.asc; check "an update with a wrong signature is refused" [ "$(version)" = "$(cat /home/version)" ]
t=$SECONDS; daily test.asc; check "our own parts update by themselves" [ "$(version)" = "$(cat /home/version).1" ]
check "the update is complete" sh -c "[ -z \"\$(dpkg --audit)\" ] && grep -q newer /etc/xdg/kwinrc && [ -e /run/reboot-required ]"
echo "ORELUNE our own update took $((SECONDS - t)) s"
rm /etc/apt/sources.list.d/test.sources; mv /tmp/aside/* /etc/apt/sources.list.d/

# Sound: a 440 Hz tone, recorded by the virtual sound card and measured by test.sh
python3 -c "
import wave,math,struct
w=wave.open('/tmp/tone.wav','wb'); w.setparams((2,2,48000,0,'NONE',''))
w.writeframes(b''.join(struct.pack('<hh',*[int(12000*math.sin(2*math.pi*440*i/48000))]*2) for i in range(144000)))"
chmod 644 /tmp/tone.wav
u=$(id -un 1000)
user $u wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; user $u wpctl set-volume @DEFAULT_AUDIO_SINK@ 1
check "a sound plays" user $u timeout 10 pw-play /tmp/tone.wav
check "the screen reader has a voice" user $u timeout 20 spd-say -w hi   # returns only once it has been spoken

# Wi-Fi: two pretend radios, one of them a password-protected access point
modprobe mac80211_hwsim radios=2; sleep 3
set -- $(ls /sys/class/net | xargs -I{} sh -c '[ -d /sys/class/net/{}/wireless ] && echo {}')
nmcli connection add type wifi ifname $1 con-name ap ssid OreluneTest mode ap ipv4.method shared wifi-sec.key-mgmt wpa-psk wifi-sec.psk orelunewifitest > /dev/null
check "a Wi-Fi hotspot starts" nmcli -w 20 connection up ap; sleep 3
await sh -c "nmcli device wifi rescan ifname $2; nmcli -t -f SSID device wifi list ifname $2 | grep -q OreluneTest"
check "Wi-Fi networks are found" sh -c "nmcli -t -f SSID device wifi list ifname $2 | grep -q OreluneTest"
check "Wi-Fi connects with a password" nmcli -w 40 device wifi connect OreluneTest password orelunewifitest ifname $2 name client
check "Wi-Fi gets an address" sh -c "nmcli -g IP4.ADDRESS device show $2 | grep -q /"
nmcli connection delete ap client > /dev/null; modprobe -r mac80211_hwsim

# Sleep: test.sh wakes the machine once it is asleep
echo "ORELUNE going to sleep"
t0=$(cat /sys/power/suspend_stats/success); systemctl suspend; sleep 8
await sh -c "[ \$(cat /sys/power/suspend_stats/success) -gt $t0 ]"
check "it sleeps and wakes up" sh -c "[ \$(cat /sys/power/suspend_stats/success) -gt $t0 ]"
check "networking is back after sleep" nm-online -q -t 30
check "the desktop survived the sleep" pgrep -x plasmashell

if [ $SCENARIO = nvidia ]; then
	# A pretend RTX 5090: the driver tool finds cards by this file. With no real card the driver can load but not draw
	d=$(ls -d /sys/bus/pci/devices/* | tail -1)
	echo pci:v000010DEd00002B85sv00001462sd00005301bc03sc00i00 > /tmp/card; mount --bind /tmp/card $d/modalias
	apt-get update > /dev/null
	ubuntu-drivers list | sed 's/^/ORELUNE offered: /' | head -4
	check "NVIDIA's driver is offered" sh -c "ubuntu-drivers list | grep -q nvidia-driver"
	check "NVIDIA's driver installs" ubuntu-drivers install
	why=$(modprobe nvidia 2>&1); echo "ORELUNE loading it says: ${why:-nothing}"
	check "Secure Boot accepts NVIDIA's driver" sh -c 'case "$1" in *[Kk]ey*|*permitted*|*"not found"*) exit 1 ;; esac' _ "$why"
fi
echo "ORELUNE waiting for the menu"
await pgrep -x "firefox(-bin)?"; check "the menu finds and opens Firefox" pgrep -x "firefox(-bin)?"
sleep 10; echo "ORELUNE checked"
echo mine > /home/went-back; touch /etc/after-the-point
/usr/lib/orelune/restore-point go-back "$point"; sync; echo "ORELUNE went back"
IN
}
# The newer version for that: the same package with a higher number and one changed setting, signed with a key that only exists here
port=$(python3 -c 'import socket; s = socket.socket(); s.bind(("127.0.0.1", 0)); print(s.getsockname()[1])')
(
	export GNUPGHOME=$w/key; mkdir -m 700 "$GNUPGHOME"; mkdir "$w/updates"
	gpg --batch --passphrase '' --quick-gen-key test ed25519 sign never; gpg --armor --export > "$w/updates/key.asc"
	dpkg-deb -R "$src"/out/orelune-desktop_*.deb "$w/newer"
	sed -i 's/^Version: .*/&.1/' "$w/newer/DEBIAN/control"; echo "# newer" >> "$w/newer/etc/xdg/kwinrc"
	dpkg-deb --root-owner-group -b "$w/newer" "$w"
	"$src/release.sh" "$w"/orelune-desktop_*.deb "$w/updates"
	gpgconf --kill gpg-agent
) > "$w/newer.log" 2>&1 || { cat "$w/newer.log"; exit 1; }
python3 -m http.server --bind 127.0.0.1 --directory "$w/updates" "$port" > /dev/null 2>&1 & web=$!

unit="[Unit]
DefaultDependencies=no
After=graphical.target
[Service]
Type=oneshot
TimeoutStartSec=infinity
Environment=WANT=$NAME SCENARIO=$sc PORT=$port LC_ALL=C.UTF-8
StandardOutput=file:/dev/ttyS0
StandardError=null
ExecStart=/bin/bash -c \"echo $(checks | gzip -9 | base64 -w0) | base64 -d | gunzip | bash\""
cred() { echo "type=11,value=io.systemd.credential.binary:$1=$(printf '%s\n' "$2" | base64 -w0)"; }

boot() { # boot STAGE [qemu arguments]
	stage=$1; shift; : > "$w/serial"
	local a=(-machine q35,accel=kvm,smm=on -cpu host -smp 4 -m 3072 -display none -device VGA -device qemu-xhci -device usb-tablet
		-nic user,model=virtio-net-pci -serial "file:$w/serial" -pidfile "$w/pid" -daemonize
		-audiodev "wav,id=snd,path=$w/$stage.wav" -device intel-hda -device hda-duplex,audiodev=snd
		-global ICH9-LPC.disable_s3=0
		-monitor "unix:$w/mon,server,nowait" -qmp "unix:$w/qmp,server,nowait"
		-smbios "$(cred systemd.extra-unit.orelune-test.service "$unit")"
		-smbios "$(cred systemd.unit-dropin.graphical.target "$(printf '[Unit]\nWants=orelune-test.service')")"
		-drive "file=$w/disk,format=$format,if=virtio,cache=none")
	[ "$sc" = bios ] || a+=(-global driver=cfi.pflash01,property=secure,value=on
		-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.ms.fd
		-drive "if=pflash,format=raw,file=$w/vars.fd")
	qemu-system-x86_64 "${a[@]}" "$@"
}
mon() { echo "$*" | socat - "unix:$w/mon"; }
shot() { mon "screendump $w/s.ppm" > /dev/null; sleep 1; convert "$w/s.ppm" "$shots/$sc-$1.png"; }
key() { mon "sendkey $1" > /dev/null; sleep "${2:-.3}"; }
typ() { local i; for ((i = 0; i < ${#1}; i++)); do key "${1:i:1}" .06; done; }
click() { # position on a 1280x800 screen
	{ echo '{"execute":"qmp_capabilities"}'; sleep .1
	echo '{"execute":"input-send-event","arguments":{"events":[{"type":"abs","data":{"axis":"x","value":'$(($1 * 32767 / 1280))'}},{"type":"abs","data":{"axis":"y","value":'$(($2 * 32767 / 800))'}}]}}'; sleep .2
	for d in true false; do echo '{"execute":"input-send-event","arguments":{"events":[{"type":"btn","data":{"down":'$d',"button":"left"}}]}}'; sleep .1; done
	} | socat - "unix:$w/qmp" > /dev/null; sleep .5
}
await() { # await TEXT SECONDS: gives up with a screenshot when the text does not appear on the serial line
	for i in $(seq "$2"); do grep -aq "ORELUNE $1" "$w/serial" && return; sleep 1; done
	shot "$stage-stuck"; report; echo "[$sc] FAIL: no \"$1\" within $2 s in the $stage system, see out/test/$sc-$stage-stuck.png"; exit 1
}
report() { cp "$w/serial" "$shots/$sc-$stage.log"; tr -d '\r' < "$w/serial" | grep -aE '^ORELUNE|failed' | sed "s/^ORELUNE/[$sc $stage]/" || true; }

windows_disk() { # Windows 11's partitions with files on them, and their checksums in .sums
	truncate -s 60G "$1"
	printf 'label: gpt\nsize=100M, type=U, name="EFI system partition"\nsize=16M, type=E3C9E316-0B5C-4DB8-817D-F92DF00215AE\nsize=59G, type=EBD0A0A2-B9E5-4433-87C0-68B6B72699C7, name="Basic data partition"\ntype=DE94BBA4-06D1-4D40-A16A-BFD50179D6AC\n' | sfdisk -q "$1"
	local l m=$w/mnt i; l=$(losetup -fP --show "$1"); mkdir "$m"
	mkfs.vfat -F32 "${l}p1" > /dev/null; mkntfs -Q -q -L Windows "${l}p3" 2> /dev/null; mkntfs -Q -q -L Recovery "${l}p4" 2> /dev/null
	mount "${l}p1" "$m"; mkdir -p "$m/EFI/Microsoft/Boot"; echo bcd > "$m/EFI/Microsoft/Boot/BCD"
	head -c 1M /dev/urandom > "$m/EFI/Microsoft/Boot/bootmgfw.efi"; cp "$m/EFI/Microsoft/Boot/bootmgfw.efi" "$m/EFI/Microsoft/Boot/copy.efi"; umount "$m"
	ntfs-3g "${l}p3" "$m"; mkdir -p "$m/Windows/System32" "$m/Users/Somchai/Documents"; echo x > "$m/Windows/System32/ntoskrnl.exe"; echo สวัสดี > "$m/Users/Somchai/Documents/บันทึก.txt"
	for i in 1 2 3 4 5 6; do head -c 100M /dev/urandom > "$m/Users/Somchai/Documents/photo$i.jpg"; done
	(cd "$m" && find . -type f ! -name .sums -print0 | xargs -0 sha256sum > .sums); umount "$m"; losetup -d "$l"
}

format=qcow2
if [ $sc = windows ]; then format=raw; windows_disk "$w/disk"; else qemu-img create -q -f qcow2 "$w/disk" 30G; fi
cp /usr/share/OVMF/OVMF_VARS_4M.ms.fd "$w/vars.fd"

boot live -cdrom "$iso" -boot d
sleep 4; shot live-start                               # the start menu, gone after 5 seconds
await checked 150; shot live
case $sc in # places in the installer's language list
thai) click 760 623; key end; for i in {1..5}; do key up; done; key ret 3; shot live-language ;;
japanese) click 760 623; key home; for i in {1..34}; do key down; done; key ret 3; shot live-language ;;
esac
click 1001 711; sleep 3; shot live-location; click 1001 711; sleep 3; shot live-keyboard; click 1001 711; sleep 5
click 333 168; sleep 2                                 # the first choice: erase disk, or install alongside
case $sc in
windows) click 800 568; sleep 2 ;;                     # the partition to shrink
encrypted) click 333 533; click 556 533; typ orelunedisktest; click 780 533; typ orelunedisktest; sleep 1 ;;
esac
shot live-disk; click 1001 711; sleep 3
typ tester; sleep 1; key tab; key tab; key tab         # full name; the login and computer name fill themselves in
typ orelunevmtest; key tab; typ orelunevmtest; sleep 1; shot live-user
click 1001 711; sleep 3; shot live-summary
if [ $sc = japanese ]; then click 976 762; else click 1001 730; fi
for i in $(seq 6); do sleep 3; key ret; sleep 7; grep -aq "ORELUNE installing" "$w/serial" && break; done # the "Install now" question
await "installer finished" 600; sleep 2; shot live-installed
report; mon quit > /dev/null; sleep 1

boot installed
[ $sc != windows ] || { sleep 7; shot installed-start; } # with two systems the start menu shows, for 10 seconds
if [ $sc = encrypted ]; then sleep 15; shot installed-passphrase; typ orelunedisktest; key ret; fi
await login 90; shot installed-login
typ orelunevmtest; key ret
await light 120; sleep 1; shot installed-light
await "waiting for a colour" 60; sleep 1; key meta_l-f9 2; shot installed-control
click 1169 145; sleep 1; click 976 234; sleep 3; shot installed-colour  # Appearance, the pink dot
click 910 71; sleep 1; shot installed-pink; key esc
# Programs already running must follow: the volume slider, blue until now
pink=$(convert "$shots/$sc-installed-pink.png" -crop 20x10+920+251 -resize 1x1! -format '%[fx:r>b+.1]' info:)
await store 120; shot installed-store
await "going to sleep" 400; shot installed
for i in $(seq 40); do mon "info status" | grep -q suspended && break; sleep 1; done
mon "info status" | grep -q suspended && echo "[$sc installed] it is asleep, waking it" || echo "[$sc installed] it never fell asleep"
sleep 2; mon system_wakeup > /dev/null # (virtio-vga stays dark after sleep, VGA does not)
await "waiting for the menu" $([ $sc = nvidia ] && echo 900 || echo 120); key shift 3; shot installed-awake
typ orelunevmtest; key ret 4                          # the lock screen
key meta_l 2; typ firefox; sleep 2; shot installed-menu; key ret
await checked 120; shot installed-browser; await "went back" 60; report
mon quit > /dev/null; sleep 1

boot back                                             # the restore point
if [ $sc = encrypted ]; then sleep 15; typ orelunedisktest; key ret; fi
await checked 150; report; mon quit > /dev/null; sleep 1
python3 - "$w/installed.wav" "$sc" <<'EOF' | tee -a "$shots/$sc-installed.log"
import sys, array
raw = open(sys.argv[1], 'rb').read()[44:]
a = array.array('h', raw[:len(raw) // 4 * 4])[::2]
loud = [i for i in range(0, len(a) - 4410, 4410) if max(a[i:i + 4410], default=0) > 1000]
hz = sorted(sum(1 for j in range(i, i + 4409) if a[j] < 0 <= a[j + 1]) * 10 for i in loud)
middle = hz[len(hz) // 2] if hz else 0
ok = len(hz) >= 20 and abs(middle - 440) <= 10
print(f"[{sys.argv[2]} installed] {'pass' if ok else 'ORELUNE FAIL'}: the tone reached the sound card ({len(hz) / 10} s at {middle} Hz)")
EOF
[ "$pink" = 1 ] && r=pass || r='ORELUNE FAIL'; echo "[$sc installed] $r: running programs take the new colour" | tee -a "$shots/$sc-installed.log"
! grep -aq 'ORELUNE FAIL' "$shots/$sc"-{live,installed,back}.log
