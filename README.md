# dotfiles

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
| `.config/opencode/` | OpenCode config, skills and AGENTS.md |
| `.config/fish/completions/` | grok shell completion |
| `.config/environment.d/`, `.config/mimeapps.list` | session env and default apps |
| `.config/gtk-3.0/`, `.config/gtk-4.0/` | GTK theme settings |
| `.config/htop/` | htop |
| `.config/systemd/user/` | docs-push timer |
| `.icons/` | cursor themes |
| `.local/bin/`, `bin/` | helper scripts, including `dotfiles-push` |
| `.config/systemd/user/dotfiles-push.*` | weekly backup timer |
| `Documents/DOCS-PUSH.sh` | weekly Documents snapshot script |
| `packages/fedora-packages.txt` | dnf packages from the old laptop |

## New laptop

```sh
sudo dnf install git gh
gh auth login

git clone https://github.com/MiguelBlair2005/dotfiles.git
cd dotfiles
./install.sh          # symlinks into $HOME, backs up anything it replaces
```

Then:

```sh
# packages: this is the full installed set of the old laptop.
# Use it as a reference or install everything (slow, pulls a lot):
sudo dnf install $(cat packages/fedora-packages.txt)

# enable the Documents backup timer (optional)
systemctl --user daemon-reload
systemctl --user enable --now docs-push.timer
systemctl --user enable --now dotfiles-push.timer

log out and back in (dwl session via ly)
```

## Weekly backup

`dotfiles-push.timer` runs `dotfiles-push` every Sunday at 20:00. The script
copies the live files in `$HOME` over their tracked copies in `home/`, commits,
and pushes to `origin/main`. Log: `~/.local/share/dotfiles-push.log`.

```sh
systemctl --user list-timers dotfiles-push.timer
~/.local/bin/dotfiles-push            # run it now
journalctl --user -u dotfiles-push.service
```

## Not in the repo

Secrets and machine-local state stay off GitHub. Copy them by hand:

- `~/.ssh/` (keys, `config`, `known_hosts`)
- `~/.gnupg/`
- `gh auth login` (re-authenticate instead of copying tokens)
- `~/.config/opencode/service.json` (contains a service password)
- browser profiles, caches, and AppImages (`~/Applications`)

Reinstall apps separately: OpenCode, T3 Code, Cursor, Helium.
