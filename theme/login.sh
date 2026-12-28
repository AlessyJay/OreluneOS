#!/bin/bash
# Gives KDE's login and lock screens our own layout: login.sh SYSTEM_ROOT OUTPUT_DIR
# Signing in and unlocking stay KDE's code: only where things are and how they look comes from overlay/.../qml/org/orelune/login.
# shortcut: made from the version of KDE that we build with, make them again with every release
set -euo pipefail
shell=usr/share/plasma/shells/org.kde.plasma.desktop/contents/lockscreen
from=$1/usr/share/sddm/themes/breeze login=$2/usr/share/sddm/themes/orelune lock=$2/$shell
mkdir -p "$login" "$lock"
cp -r "$from"/{Background,KeyboardButton,Login,Main,SessionButton}.qml "$from"/{faces,metadata.desktop,theme.conf} "$login/"
cp "$1/$shell"/{LockScreenUi,MainBlock}.qml "$lock/"
sed -i 's/^import org.kde.breeze.components$/&\nimport org.orelune.login/
	s/^\( *\)PlasmaExtras.PasswordField {/\1SecretPill {/; s/^\( *\)PlasmaComponents3.TextField {/\1TextPill {/; s/^\( *\)PlasmaComponents3.Button {/\1GoButton {/
	s|^\( *\)y: (.*userList.y + mainStack.y)/2 - height/2$|\1y: Math.round(parent.height * .1) + mainStack.y|' "$login"/{Main,Login}.qml "$lock"/*.qml
sed -i 's|^background=.*|background=/usr/share/wallpapers/Orelune/contents/images_dark/3840x2160.jpg|; s|^logo=.*|logo=/usr/share/icons/hicolor/scalable/apps/orelune.svg|' "$login/theme.conf"
sed -i 's/^Name=.*/Name=OreluneOS/; s/^Description=.*/Description=OreluneOS/; s/^Theme-Id=.*/Theme-Id=orelune/; /^Screenshot=/d; /^Name\[/d; /^Description\[/d' "$login/metadata.desktop"
found=$(cat "$login"/{Main,Login}.qml "$lock"/*.qml | grep -cE '^import org.orelune.login$|^ *(SecretPill|TextPill|GoButton) \{$|height \* \.1\) \+ mainStack.y$')
[ "$found" = 11 ] || { echo "login.sh: KDE's login or lock screen has changed ($found of 11 places found), adapt our edits" >&2; exit 1; }
