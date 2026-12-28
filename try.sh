#!/bin/bash
# Opens OreluneOS in a window on the desktop, to click around in. It runs in a virtual computer with an empty disk of its own:
# installing works there too, nothing reaches the real PC, and everything is forgotten when the window closes. From Windows:
#   wsl -d Ubuntu-26.04 -u root -- ./try.sh
set -euo pipefail
src=$(cd "$(dirname "$0")" && pwd)
. "$src/orelune.conf"
disk=$(mktemp /var/tmp/orelune-try.XXXX); trap 'rm -f "$disk"' EXIT
qemu-img create -q -f qcow2 "$disk" 40G
# Windows shows the window and plays the sound. Root has no runtime folder of its own, so take the one made for that
export DISPLAY=${DISPLAY:-:0} PULSE_SERVER=${PULSE_SERVER:-unix:/mnt/wslg/PulseServer} XDG_RUNTIME_DIR=/mnt/wslg/runtime-dir
# The PC's graphics card draws the window, through Windows. Without one QEMU does, slowly
gfx=(-device virtio-vga,xres=1600,yres=900 -display sdl)
if [ -e /dev/dxg ]; then
	gfx=(-device virtio-vga-gl,xres=1920,yres=1080 -display "sdl,gl=on")
	export SDL_VIDEODRIVER=x11 LD_LIBRARY_PATH=/usr/lib/wsl/lib GALLIUM_DRIVER=d3d12; unset WAYLAND_DISPLAY
	[ ! -e /usr/lib/wsl/lib/nvidia-smi ] || export MESA_D3D12_DEFAULT_ADAPTER_NAME=NVIDIA
fi
qemu-system-x86_64 -name "$NAME" -machine q35,accel=kvm -cpu host -smp 8 -m 6144 \
	"${gfx[@]}" -device qemu-xhci -device usb-tablet \
	-nic user,model=virtio-net-pci -audiodev pa,id=a -device ich9-intel-hda -device hda-output,audiodev=a \
	-drive if=pflash,format=raw,readonly=on,file=/usr/share/OVMF/OVMF_CODE_4M.fd \
	-drive if=none,id=disk,format=qcow2,file="$disk" -device virtio-blk-pci,drive=disk,bootindex=1 \
	-drive if=none,id=cd,media=cdrom,readonly=on,file="$src/out/${NAME,,}-$VERSION-amd64.iso" -device ide-cd,drive=cd,bootindex=2 "$@"
