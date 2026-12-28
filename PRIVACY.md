# Privacy in OreluneOS

*For OreluneOS 0.1. Last changed on 28 December 2026.*

**The short version:** we collect nothing. There is no account, no tracking and no advertising, and we have no server that hears from your computer. Your files, your passwords and what you search for stay on it.

To get updates and apps, your computer has to talk to servers that others run. As with every website, they see your internet address and when you connected. This page says who they are, and when it happens.

## By itself

| What for | Whom it contacts | What it sends besides your internet address |
| :--- | :--- | :--- |
| The right time | `ntp.ubuntu.com` (Canonical) | Nothing about you |
| Updates of the system, every day | `archive.ubuntu.com`, `security.ubuntu.com` (Canonical) | Which packages it loads |
| Ubuntu’s news and extra security offers, together with those updates | `motd.ubuntu.com`, `esm.ubuntu.com`, `livepatch.canonical.com`, `contracts.canonical.com` (Canonical) | Technical facts, such as the versions of the system and its kernel |
| Updates of Firefox, every day | `packages.mozilla.org` (Mozilla) | Which packages it loads |
| The list of firmware updates for your hardware | `cdn.fwupd.org` (Linux Vendor Firmware Service) | The versions of the system and its kernel, and your language. Reports about your hardware are off |
| Updates of apps from Flathub, every day | `dl.flathub.org` (Flathub) | Which apps it loads |

## When you do something

| When you | Whom it contacts | What it sends besides your internet address |
| :--- | :--- | :--- |
| Start OreluneOS from a USB stick, where the installer opens by itself | `geoip.ubuntu.com` (Canonical), to suggest your time zone | Nothing more. You can choose another time zone |
| Open the App Store | `flathub.org`, `dl.flathub.org` (Flathub) and `odrs.gnome.org` (GNOME), for lists and ratings | Your language. **What you search for stays on your computer** |
| Open an app’s page there | The servers that hold its pictures: Flathub’s, Ubuntu’s or those of the app’s makers | Which pictures it loads |
| Install an app or a driver | Flathub or Ubuntu | Which app or driver it loads |
| Choose the “Automatic” look | `api.beacondb.net` (beaconDB), to find out where you are and when the sun sets | The Wi-Fi networks nearby, or only your internet address if there are none |

You never have to choose “Automatic”: light and dark can be switched by hand, and then nobody is asked where you are.

## In your own network

Your computer looks for printers, and other devices in the same network can see its name and ask whether it is there. The firewall refuses everything else that comes from outside, unless you allow it.

## What others’ programs do

Firefox and the apps that you install follow the rules of their makers. Firefox can send Mozilla technical data about how it is used. You can turn that off in its settings, under “Privacy & Security”. Mozilla explains it in the [Firefox privacy notice](https://www.mozilla.org/privacy/firefox/).

KDE’s desktop can send feedback to KDE, but only after you turn it on in System Settings.

## Your files

They lie on your disk and nowhere else. You can encrypt the disk while installing. Then nobody can read it without your password, not even we. If you forget that password, nobody can bring your files back.

## Changes and questions

When something here changes, this page changes with it, and its [history](https://github.com/AlessyJay/OreluneOS/commits/main/PRIVACY.md) shows what was different before. Questions are welcome [as an issue](https://github.com/AlessyJay/OreluneOS/issues). Issues are public, so please leave out anything private.
