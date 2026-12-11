#!/bin/sh
# Build dwl and dwlb from the snapshots in this directory, install the
# dwl session, enable ly on tty1, and remove sddm and sway.
# Run after ./install.sh from the repo root. Needs sudo and network.
set -eu

SETUP=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)

sudo dnf install -y gcc make git pkgconf wlroots-devel fcft-devel wayland-devel wayland-protocols-devel libxkbcommon-devel pixman-devel libinput-devel systemd-devel wlopm tuned

mkdir -p "$HOME/code"
if [ ! -d "$HOME/code/dwl" ]; then
  git clone --branch v0.9 --depth 1 https://codeberg.org/dwl/dwl "$HOME/code/dwl"
fi
cp "$SETUP/dwl/dwl.c" "$SETUP/dwl/Makefile" "$SETUP/dwl/config.h" "$SETUP/dwl/shiftview.c" "$HOME/code/dwl/"
cp "$SETUP/dwl-ipc-unstable-v2.xml" "$HOME/code/dwl/protocols/"
make -C "$HOME/code/dwl"
sudo make -C "$HOME/code/dwl" install

if [ ! -d "$HOME/code/dwlb" ]; then
  git clone --depth 1 https://github.com/kolunmi/dwlb "$HOME/code/dwlb"
  git -C "$HOME/code/dwlb" fetch --depth 1 origin 48dbe00bdb98a1ae6a0e60558ce14503616aa759 || true
  git -C "$HOME/code/dwlb" checkout 48dbe00bdb98a1ae6a0e60558ce14503616aa759 || true
fi
cp "$SETUP/dwlb/dwlb.c" "$SETUP/dwlb/config.h" "$HOME/code/dwlb/"
cp "$SETUP/dwl-ipc-unstable-v2.xml" "$HOME/code/dwlb/protocols/"
make -C "$HOME/code/dwlb"
sudo make -C "$HOME/code/dwlb" install

mkdir -p /tmp/idle-inhibitor-build
wayland-scanner client-header /usr/share/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml /tmp/idle-inhibitor-build/idle-inhibit-v1-protocol.h
wayland-scanner private-code /usr/share/wayland-protocols/unstable/idle-inhibit/idle-inhibit-unstable-v1.xml /tmp/idle-inhibitor-build/idle-inhibit-v1-protocol.c
gcc -O2 -I/tmp/idle-inhibitor-build -o "$HOME/.local/bin/idle-inhibitor" "$SETUP/idle-inhibitor.c" /tmp/idle-inhibitor-build/idle-inhibit-v1-protocol.c $(pkg-config --cflags --libs wayland-client)

sudo install -m755 "$SETUP/dwl-session" /usr/local/bin/dwl-session
sudo install -D -m644 "$SETUP/dwl.desktop" /usr/share/wayland-sessions/dwl.desktop
sudo sed -i 's/^save = .*/save = false/' /etc/ly/config.ini

sudo systemctl enable ly@tty1.service
sudo sed -i 's/^shell = true/shell = false/' /etc/ly/config.ini
sudo sed -i 's|^xsessions = .*|xsessions = null|' /etc/ly/config.ini
sudo sed -i 's|^xinitrc = .*|xinitrc = null|' /etc/ly/config.ini
# Bluetooth stays off until turned on from the bar menu.
sudo sed -i 's/^#AutoEnable=true/AutoEnable=false/; s/^AutoEnable=true/AutoEnable=false/' /etc/bluetooth/main.conf
sudo systemctl restart bluetooth || true
sudo systemctl enable tuned.service
sudo rm -f /etc/dnf/protected.d/fedora-sway.conf
sudo dnf remove -y sddm sway sway-config-fedora || true

echo "Done. Log out and choose dwl at the ly prompt on tty1."
