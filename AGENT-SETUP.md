# Setting up this machine from GitHub: instructions for an AI agent

The user will give you this repo's clone URL. Your job is to reproduce
this laptop setup on the machine you are running on. Work through the
steps in order. Ask the user only where a step says to ask.

## Before you start

- Assume Fedora, UEFI, one internal display. The documented target is
  an HP EliteBook 840 G3 with the internal panel as eDP-1 at scale 1.5.
- One step needs sudo. Tell the user that step is coming and that they
  will need to approve it. Never ask for a password in plain chat text;
  use whatever secure prompt your harness offers.
- If the machine has uncommitted user work or existing configs, stop
  and tell the user before overwriting anything. `install.sh` backs up
  files it replaces to `~/.bare-dwl-backup/<timestamp>/`.

## Steps

1. Install git if missing: `sudo dnf install -y git`
2. Clone this repo: `git clone <repo-url> ~/bare-dwl`
3. Run `./install.sh` inside the clone. It symlinks the config files
   under `home/` into `$HOME` and backs up anything replaced.
4. Run `./dwl-setup/install-dwl.sh`. Needs sudo and network. It
   installs build deps and runtime packages, builds dwl and dwlb from
   the snapshots in `dwl-setup/`, installs the dwl session, enables
   ly on tty1, and removes sddm and sway if present.
5. Enable the backup timers:
   `systemctl --user enable --now bare-dwl-push.timer docs-push.timer`
6. Clone Documents the same way:
   `MiguelBlair2005/documents` into `~/Documents` (private; needs
   GitHub login on this machine, otherwise report it as manual).
   Agent settings need no separate clone: they arrive via the
   `home/.config/opencode` mirror in step 3.
7. Tell the user the hand-copy list. These never go on GitHub:
   browser profiles and passwords, SSH and GPG keys, keyrings.
   AppImages go in `~/Applications` downloaded or copied by hand:
   T3 Code (official pingdotgg/t3code release), Helium, Cursor.
   The `noodle` binary is a poteto/noodle v0.1.5 build; rebuild from
   upstream or copy the file.
   Handy (voice typing) is in `packages/fedora-packages.txt`, but its
   package comes from the third-party repo `handy-reprox`, which is
   unsigned (`gpgcheck=0`) and disabled on the source laptop. Do not
   install it silently. Tell the user and only enable that repo if
   they agree to an unsigned package.
8. Log out and back in through ly with the dwl session, or reboot if
   the user agrees. Then verify and report, with evidence:
   - `systemctl --failed` and `systemctl --user list-units --failed`
     show 0 units
   - dwl, dwlb, and mako each running once
   - `systemctl --user is-active xdg-desktop-portal.service
     xdg-desktop-portal-wlr.service graphical-session.target`
     all active
   - exactly 1 gnome-keyring daemon process
   - `systemctl --user start bare-dwl-push.service` succeeds and
     pushes

## Rules

- Never commit secrets, keys, passwords, browser profiles, or caches.
  `bare-dwl-push` excludes them by filename and scans staged content.
  Do not bypass it.
- Bluetooth stays off at login by user preference. Do not enable
  AutoEnable or power it on at boot.
- The repo is the only source for bemenu files: launcher, theme,
  network, clipboard, power and the bar menus. After installing, find
  any bemenu-related file outside the repo (other launchers, theme
  files, BEMENU_OPTS, /etc/bemenu*, ~/.config/bemenu). Delete it if
  safe. If it is not something to open but unsafe to delete, hide it
  instead, for example rename it or comment it out.
- Report to the user what was installed, what still needs their hand,
  and the verification output. Do not claim success without showing it.
