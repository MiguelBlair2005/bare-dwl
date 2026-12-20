# Bare dwl

Laptop setup for a Fedora + dwl desktop, kept as plain files that mirror `$HOME`.
Clone it on a new machine and run `./install.sh`.

## Layout

Everything under `home/` maps 1:1 to `$HOME`:

| Path | What |
| --- | --- |
| `.bashrc`, `.bash_profile`, `.profile` | shell startup |
| `.gitconfig` | git identity and gh credential helper |
| `.config/waybar/` | bar config, style and menu scripts |
| `.config/dunst/`, `.config/mako/` | notification daemons |
| `.config/foot/` | terminal |
| `dwl-setup/` | dwl and dwlb build snapshot, session files, install script |
| `.config/opencode/` | OpenCode config, skills and AGENTS.md |
| `.config/fish/completions/` | grok shell completion |
| `.config/environment.d/`, `.config/mimeapps.list` | session env and default apps |
| `.config/gtk-3.0/`, `.config/gtk-4.0/` | GTK theme settings |
| `.config/htop/` | htop |
| `.config/systemd/user/` | docs-push timer |
| `.icons/` | cursor themes |
| `.local/bin/`, `bin/` | helper scripts, including `bare-dwl-push` |
| `.config/systemd/user/bare-dwl-push.*` | weekly backup timer |
| `Documents/DOCS-PUSH.sh` | weekly Documents snapshot script |
| `packages/fedora-packages.txt` | dnf packages from the old laptop |

## New laptop

```sh
sudo dnf install git gh gcc make pkgconf
gh auth login

git clone https://github.com/MiguelBlair2005/bare-dwl.git
cd bare-dwl
./install.sh          # symlinks into $HOME, backs up anything it replaces
sudo dnf install $(cat packages/fedora-packages.txt)
./dwl-setup/install-dwl.sh   # builds dwl and dwlb, installs the session, enables ly, removes sddm and sway
sudo systemctl enable tuned.service powertop.service   # powersave profile plus device tunables at boot

# enable the Documents backup timer (optional)
systemctl --user daemon-reload
systemctl --user enable --now docs-push.timer
systemctl --user enable --now bare-dwl-push.timer

log out and back in (dwl session via ly)
```

## Weekly backup

`bare-dwl-push.timer` runs `bare-dwl-push` every Sunday at 20:00. The script
copies the live files in `$HOME` over their tracked copies in `home/`, commits,
and pushes to `origin/main`. Log: `~/.local/share/bare-dwl-push.log`.

```sh
systemctl --user list-timers bare-dwl-push.timer
~/.local/bin/bare-dwl-push            # run it now
journalctl --user -u bare-dwl-push.service
```

## Not in the repo

Secrets and machine-local state stay off GitHub. Copy them by hand:

- `~/.ssh/` (keys, `config`, `known_hosts`)
- `~/.gnupg/`
- `gh auth login` (re-authenticate instead of copying tokens)
- `~/.config/opencode/service.json` (contains a service password)
- browser profiles and caches. AppImages go in `~/Applications` by hand: T3 Code from the official pingdotgg/t3code release, Helium and Cursor from their sites.

Reinstall apps separately: OpenCode, T3 Code, Cursor, Helium.

Handy (voice typing) comes from the third-party repo `handy-reprox`, which is unsigned (`gpgcheck=0`) and disabled by default here. Ask before enabling it.

## Extra binaries not in this repo

- `~/.local/bin/noodle` is a build of github.com/poteto/noodle v0.1.5 (Go, built 2026-11-27). It is not committed here. Rebuild it from upstream or copy the binary by hand on a fresh machine.
