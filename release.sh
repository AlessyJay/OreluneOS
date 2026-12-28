#!/bin/bash
# Puts our package into our update source, signed. Computers with OreluneOS look there every day.
# Runs as root on Ubuntu 26.04, after test.sh has passed on the same build:
#   release.sh                    out/orelune-desktop_*.deb into out/updates. Uploading that folder is a step of its own
#   release.sh PACKAGE FOLDER     another package or folder, for test.sh
#   release.sh key                once: makes the key that signs, and asks for a password for it. Whoever has both can install anything
#                                 on every computer with OreluneOS. So the key lies outside this project, and a copy belongs in a drawer
set -euo pipefail
export LC_ALL=C
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
say() { echo "release.sh: $*" >&2; exit 1; }
public=$src/overlay/etc/apt/keyrings/orelune.asc
export GPG_TTY; GPG_TTY=$(tty) || true # where gpg asks for the password
[ -n "${GNUPGHOME:-}" ] || { export GNUPGHOME=$HOME/.orelune-signing; real=1; }
if [ "${1:-}" = key ]; then
	mkdir -p -m 700 "$GNUPGHOME"
	[ -z "$(gpg -K)" ] && [ ! -e "$public" ] || say "there is a key already"
	echo "pinentry-timeout 3600" > "$GNUPGHOME/gpg-agent.conf"; gpgconf --kill gpg-agent # else the password window closes after a minute
	gpg --quick-gen-key "$NAME updates" ed25519 sign never
	gpg --armor --export > "$public"
	echo "Copy the folder $GNUPGHOME to a USB stick now: without it no computer with $NAME takes our updates any more."
	exit
fi
[ -n "$(gpg -K 2> /dev/null)" ] || say "no key yet: run release.sh key"
deb=${1:-$(ls "$src"/out/orelune-desktop_*.deb)} dir=${2:-$src/out/updates}/$SUITE
mkdir -p "$dir/by-hash/SHA256"
cp "$deb" "$dir/"; cd "$dir"
ls -v orelune-desktop_*.deb | head -n -3 | xargs -r rm -- # someone may be loading the last one right now
dpkg-scanpackages --multiversion . 2> /dev/null > Packages; gzip -9nkf Packages
{
	printf '%s\n' "Origin: $NAME" "Label: $NAME" "Suite: $SUITE" "Codename: $SUITE" "Architectures: amd64" "Date: $(date -u '+%a, %d %b %Y %H:%M:%S UTC')" "Acquire-By-Hash: yes" SHA256:
	for f in Packages Packages.gz; do
		sum=$(sha256sum "$f" | cut -d' ' -f1); echo " $sum $(stat -c %s "$f") $f"
		cp "$f" "by-hash/SHA256/$sum" # so nobody gets a new list with an old signature while the files are being replaced
	done
} > Release
gpg --yes --clearsign --output InRelease Release
if [ -n "${real:-}" ]; then
	gpg --dearmor < "$public" > "$GNUPGHOME/public.gpg"
	gpgv -q --keyring "$GNUPGHOME/public.gpg" InRelease 2> /dev/null || say "signed with another key than the one in the image"
fi
echo "$dir: $(basename "$deb")"
