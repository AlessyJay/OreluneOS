<div align="center">

<br />

<img src="art/logo.svg" alt="The OreluneOS logo: a golden crescent moon with a star" width="104" />

# OreluneOS

### A calm, moonlit desktop for everyone

A free operating system for your PC, built on **Ubuntu 26.04 LTS** and **KDE Plasma**.<br />
It adds a glass look of its own, an App Store that knows the programs you used before, and updates you can undo.

<br />

![Version 0.1, preview](https://img.shields.io/badge/version-0.1%20preview-C8923A?style=for-the-badge&labelColor=0C1F45)
![Based on Ubuntu 26.04 LTS](https://img.shields.io/badge/based%20on-Ubuntu%2026.04%20LTS-2E6BE6?style=for-the-badge&labelColor=0C1F45)
![Desktop: KDE Plasma on Wayland](https://img.shields.io/badge/desktop-KDE%20Plasma%20%C2%B7%20Wayland-2E6BE6?style=for-the-badge&labelColor=0C1F45)
![Own parts in C++ and Qt 6](https://img.shields.io/badge/own%20parts-C%2B%2B%20%C2%B7%20Qt%206-2E6BE6?style=for-the-badge&labelColor=0C1F45)
![Price: free](https://img.shields.io/badge/price-free-3F9C4A?style=for-the-badge&labelColor=0C1F45)

[**The look**](#the-look) &nbsp;&bull;&nbsp; [**Motion**](#it-moves-like-the-moon) &nbsp;&bull;&nbsp; [**App Store**](#an-app-store-that-knows-your-old-programs) &nbsp;&bull;&nbsp; [**Security**](#security-you-can-see) &nbsp;&bull;&nbsp; [**Updates**](#updates-you-can-undo) &nbsp;&bull;&nbsp; [**What it needs**](#what-it-needs) &nbsp;&bull;&nbsp; [**What is tested**](#what-is-tested-and-what-isnt)

<br />

<picture>
  <source media="(prefers-color-scheme: light)" srcset="art/readme/desktop-light.webp" />
  <img src="art/readme/desktop-dark.webp" alt="The OreluneOS desktop: a window with pictures, the glass Control Center open at the top right, and the dock at the bottom, in front of a moon over blue hills" width="100%" />
</picture>

<sub>A real screenshot. It follows your GitHub theme: switch between light and dark and it switches too.</sub>

</div>

<br />

> [!IMPORTANT]
> **OreluneOS 0.1 is a preview.** It installs, starts and passes its tests in virtual machines. It hasn't been tried on real computers yet, and there is no download yet. If you like, you can [build it yourself](BUILDING.md).

<br />

## Why OreluneOS?

<table>
  <tr>
    <td width="50%" valign="top">
      <h3>Glass you can still read</h3>
      <p>The bar, the dock and the menus bend and blur what lies behind them. In front of a bright page they darken by themselves, so the words stay readable. One switch turns the glass off.</p>
    </td>
    <td width="50%" valign="top">
      <h3>A home for people who switch</h3>
      <p>Type “photoshop” into the App Store and it shows the apps that do the same job. It knows 32 well-known Windows and Mac programs.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Updates with a way back</h3>
      <p>Before an update, the system remembers how it was. If something breaks, go back to that point, from the App Store or from the start menu. Your own files stay as they are.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Protected from the first start</h3>
      <p>The firewall is on, security updates install themselves every day, and Secure Boot stays on. Encrypting the disk is one tick in the installer.</p>
    </td>
  </tr>
  <tr>
    <td width="50%" valign="top">
      <h3>Light on memory</h3>
      <p>The whole desktop uses between 0.8 and 1.1 GB of memory after starting, measured in the virtual machines of our tests.</p>
    </td>
    <td width="50%" valign="top">
      <h3>Free, and quiet</h3>
      <p>No price, no account, no ads. What you search for in the App Store stays on your computer.</p>
    </td>
  </tr>
</table>

<br />

## The look

Everything you see was drawn for OreluneOS: the wallpapers, the app icons, the line icons, the folders, the window buttons, the sign-in screen and the start menu. Light and dark are both finished designs, and the build stops when a colour would be hard to read.

| Light | Dark |
| :---: | :---: |
| <img src="art/readme/desktop-light.webp" alt="The desktop in light" /> | <img src="art/readme/desktop-dark.webp" alt="The desktop in dark" /> |

### Your apps on glass

Press the <kbd>Meta</kbd> key (the one with the Windows logo) and start typing. The hills and the moon shine through the panel, and its edge catches the light.

<img src="art/readme/apps.webp" alt="The app menu, a glass panel with a search field and rows of app icons, in front of the night wallpaper" width="100%" />

### Make it yours

Eight accent colours, any colour you mix yourself, or one taken from your wallpaper. Four wallpapers, each painted for day and for night. Light, dark, or automatic with sunset.

<img src="art/readme/colours.webp" alt="Four desktops with different wallpapers and accent colours: blue, teal, pink and grey" width="100%" />

<br />

## It moves like the moon

Every animation comes from one idea: the phases of the moon.

<picture>
  <source media="(prefers-reduced-motion: reduce)" srcset="art/readme/moon-phases.webp" />
  <img src="art/readme/moon.webp" alt="Film: a window shrinks into a full moon that wanes and sets in the dock, comes back, and then daylight sweeps over the desktop" width="100%" />
</picture>

- **Minimize a window** and it becomes a full moon, wanes and sets in the dock. Bring it back and it waxes.
- **Switch between light and dark** and the new look moves over the screen like the edge between day and night on the moon.
- **Open a window** and it rises with a glint of moonlight.
- **Sign in** and a moon fills up while your desktop loads.

They run on the graphics card, cost nothing while nothing moves, and stop when you turn animations off.

<img src="art/readme/moon-phases.webp" alt="Six moments of a window being minimized: window, full moon, waning moon, half moon, crescent, gone" width="100%" />

<br />

## An App Store that knows your old programs

Flathub and Ubuntu in one place: more than 3,400 apps, with search that understands words such as “offline”, “open source” and “small”.

<img src="art/readme/store.webp" alt="The App Store with an app of the day, a row of old programs with their replacements, and popular apps" width="100%" />

| Coming from Windows or a Mac | An app’s page |
| :---: | :---: |
| <img src="art/readme/store-photoshop.webp" alt="Searching for photoshop shows GIMP and Krita as apps that do the same job" /> | <img src="art/readme/store-app.webp" alt="The page of the painting app Krita with rating, size, pictures and what it can reach on the computer" /> |

- **Find it:** filter by rating, download size, age, last update, language, works offline, open source, from its real makers, or can’t see your files. Sort in seven ways.
- **Know it:** who made it, how big it is, and what it can reach on your computer, in plain words.
- **Get it:** one click. If Flathub and Ubuntu both have an app, you choose which one.
- **Games:** Steam and controllers are ready to use. A 3D racing game from the App Store ran at 71 frames per second on average, in a virtual machine on a gaming PC.

<details>
<summary><b>The programs it has an answer for</b></summary>
<br />

Adobe Photoshop, Adobe Illustrator, Adobe Lightroom, Adobe Premiere, Adobe After Effects, Adobe InDesign, Adobe Acrobat, Adobe Audition, Microsoft Office, Microsoft Word, Microsoft Excel, Microsoft PowerPoint, Microsoft Outlook, Microsoft OneNote, Microsoft Paint, Microsoft Project, Microsoft Visio, Visual Studio, Notepad++, WinRAR, iTunes, uTorrent, Internet Download Manager, AutoCAD, SketchUp, FaceTime, LINE, CCleaner, Rufus, TeamViewer, BlueStacks, Snipping Tool.

These names belong to their owners. OreluneOS has nothing to do with them.

</details>

<br />

## Security you can see

The Control Center shows what protects you, and says so in plain words when something is off.

<table>
  <tr>
    <td width="42%" valign="top"><img src="art/readme/security.webp" width="410" alt="The Security page of the Control Center with the firewall and security updates on, and a warning that the screen lock is off" /><br /><sub>A real screenshot of the system before it is installed: the screen doesn’t lock there, and it says so.</sub></td>
    <td valign="top">

| Protection | How it is set |
| :--- | :--- |
| **Firewall** | On. Other computers can’t connect to yours |
| **Security updates** | Every day, by themselves, from Ubuntu and Mozilla |
| **Secure Boot** | Supported, with Ubuntu’s signed start files and kernel |
| **AppArmor** | On, with Ubuntu’s profiles |
| **Disk encryption** | Your choice while installing |
| **Screen lock** | On, after a few minutes |
| **Apps from Flathub** | Run in a sandbox. The App Store tells you what each can reach |

</td>
  </tr>
</table>

The foundation is Ubuntu’s: the same kernel, the same packages, the same security updates. We don’t invent security of our own.

<br />

## Updates you can undo

<img src="art/readme/updates.webp" alt="The Updates page of the App Store with one part of the system, called OreluneOS, ready to install" width="100%" />

1. **Before** an update, the system keeps a restore point. It takes seconds and almost no space.
2. **After** it, everything goes on as usual. A restart is only offered when it is needed.
3. **If something is wrong**, choose “Go back”. The system returns to how it was. Your documents, pictures and personal settings stay.

If the desktop doesn’t start any more, the same list is in the start menu.

<br />

## Ready when you are

| To do this | There is |
| :--- | :--- |
| Browse the web | **Firefox**, unmodified, updated by Mozilla |
| Write, calculate, present | **LibreOffice**, with fonts that keep the layout of Word files |
| Look after your files | **Files**, **Archive Manager**, **Disks** |
| Pictures, music, films | **Photos** (iPhone pictures too), **Music**, **Videos** |
| Read and scan | **Document Viewer**, **Scanner** |
| Everything else | **Text Editor**, **Calculator**, **Screenshot**, **Terminal**, **Printers** |

**Languages:** our own parts speak English, Thai and Japanese. The rest of the system speaks many more, and fonts for every script are included.

**Accessibility:** a screen reader (Orca), full keyboard use in our own parts, and colours that are checked for contrast.

<details>
<summary><b>Keyboard shortcuts</b></summary>
<br />

| Press | and you get |
| :--- | :--- |
| <kbd>Meta</kbd> | The app menu. Start typing to search |
| <kbd>Alt</kbd> + <kbd>Space</kbd> | Search from anywhere, with a calculator |
| <kbd>Meta</kbd> + <kbd>E</kbd> | Files |
| <kbd>Meta</kbd> + <kbd>I</kbd> | System Settings |
| <kbd>Meta</kbd> + <kbd>V</kbd> | What you copied before |
| <kbd>Meta</kbd> + <kbd>.</kbd> | Emoji |
| <kbd>Meta</kbd> + <kbd>L</kbd> | Lock the screen |
| <kbd>Meta</kbd> + <kbd>D</kbd> | Peek at the desktop |
| <kbd>Meta</kbd> + <kbd>W</kbd> | All windows at a glance |
| <kbd>Meta</kbd> + <kbd>←</kbd> or <kbd>→</kbd> | Put the window on the left or right half |
| <kbd>Alt</kbd> + <kbd>Tab</kbd> | The next window |
| <kbd>Meta</kbd> + <kbd>Shift</kbd> + <kbd>S</kbd>, or <kbd>Print</kbd> | A picture of the screen |
| <kbd>Ctrl</kbd> + <kbd>Alt</kbd> + <kbd>T</kbd> | Terminal |

<kbd>Meta</kbd> is the key with the Windows logo.

</details>

<br />

## What it needs

| Your PC | What it needs |
| :--- | :--- |
| **Processor** | 64-bit Intel or AMD |
| **Memory** | 2 GB at least. The tests run with 3 GB |
| **Disk** | 15 GB at least. The tests use 30 GB |
| **Start** | UEFI (Secure Boot can stay on) or BIOS |

You can try it from a USB stick before installing anything. The ISO is 2.5 GB.

**Build it yourself.** On Ubuntu 26.04, or in WSL on Windows, two commands make the ISO and test it:

```bash
sudo ./build.sh
sudo ./test.sh
```

[BUILDING.md](BUILDING.md) says what to install first, and what is where.

<br />

## What is tested, and what isn’t

Something counts as working only after a test has passed on the finished ISO. Each run starts the ISO, installs it, restarts, signs in, checks the system, installs an update, and at the end goes back to before it.

| Installed like this | Checks passed |
| :--- | :---: |
| With UEFI and Secure Boot | 81 of 81 |
| With BIOS, for older computers | 79 of 79 |
| With an encrypted disk | 82 of 82 |
| Next to Windows (its partitions and files) | 84 of 84 |
| In Thai | 85 of 85 |
| In Japanese, with its typing helper | 85 of 85 |
| With NVIDIA’s driver, for a pretend card | 84 of 84 |

**Not known to work yet:**

- Real Wi-Fi, sound, Bluetooth and graphics chips, and sleep on a real laptop. The tests use virtual ones.
- Installing next to a real Windows. The test disk has its partitions and files, but not a running Windows, and none locked with BitLocker.
- Pictures drawn by NVIDIA’s driver. The right one is offered for an RTX 5090, installs, and Secure Boot accepts it, but the tests have no real card.
- Our Thai and Japanese texts. No native speaker has read them yet.

If you can help with one of these, please [open an issue](https://github.com/AlessyJay/OreluneOS/issues).

<br />

## What comes next

- [ ] First start on real computers: a desktop and a laptop
- [ ] An update source for our own parts (built and tested, not open yet)
- [ ] A download, with a privacy notice
- [ ] Thai and Japanese read by native speakers
- [ ] A real Windows next to it, large screens and several screens

<br />

## How it is made

OreluneOS doesn’t start from zero. Ubuntu brings the kernel, the drivers and the security updates. KDE brings the desktop. Our own parts are written mainly in C++ and QML and come as one package of 5 MB.

| Part of the source | What it does |
| :--- | :--- |
| [`src/store/`](src/store/) | The App Store, with updates and going back |
| [`src/control/`](src/control/) | The Control Center in the top bar |
| [`src/phases/`](src/phases/) | The change between light and dark |
| [`patches/`](patches/) | The glass, the window style and a more readable installer, as changes to KDE’s and Calamares’ code |
| [`theme/`](theme/) | Colours, icons, wallpapers, bar and dock, all drawn by scripts |
| [`overlay/`](overlay/) | Settings, the app menu, restore points, the sign-in screen |
| [`po/`](po/) | Translations |
| [`test.sh`](test.sh) | The tests |

<details>
<summary><b>Questions</b></summary>
<br />

**Is this Ubuntu?** It is built from Ubuntu’s packages and gets Ubuntu’s updates. It is a project of its own, and not made or approved by Canonical.

**Can it run Windows programs?** Not by itself. The App Store has Bottles, which runs many of them, and Steam, which runs many Windows games. Look for a Linux app first, that works best.

**Can I use it on the internet?** Yes. What faces the internet is Ubuntu’s and Mozilla’s and updates itself every day. Our own parts are new, and nobody from outside has checked them yet.

**Does it send anything about me?** There is no account and no tracking by us. The App Store loads lists from Flathub, ratings from GNOME’s rating server, and an app’s pictures when you open its page. As with every website, those servers see your internet address.

</details>

<br />

## Take part

Found something odd, or have an idea? [Open an issue](https://github.com/AlessyJay/OreluneOS/issues). A picture and what you did just before help the most.

<br />

## Licence

OreluneOS’ own parts are free software under the [GNU General Public License](LICENSE), version 3 or any later version: use them, change them and pass them on, and keep what you pass on just as free. Our changes to KDE’s and Calamares’ code, in [`patches/`](patches/), stay under the licences of those projects. The programs in the ISO that others made keep their own.

<br />

---

<div align="center">

<sub>
OreluneOS stands on the work of <a href="https://ubuntu.com">Ubuntu</a>, <a href="https://kde.org">KDE</a>, <a href="https://www.debian.org">Debian</a>, <a href="https://flathub.org">Flathub</a>, <a href="https://www.mozilla.org/firefox/">Mozilla</a> and <a href="https://calamares.io">Calamares</a>. Thank you.<br />
Ubuntu is a trademark of Canonical Ltd., Firefox of the Mozilla Foundation, Windows of Microsoft. OreluneOS is not affiliated with any of them.
</sub>

</div>
