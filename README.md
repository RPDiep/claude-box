# claude-box

Run [Claude Desktop](https://claude.ai/download) for Linux in a rootless podman container. Claude gets its
own home folder (`~/.local/share/claude-box/home`) and sees only the host folders you list in `folders`.
Your `~/.ssh` keys, keyrings, browser profiles and the rest of `~` stay invisible.

Claude Desktop is downloaded from Anthropic's signed apt repo at build time; nothing of it is redistributed here.

> Unofficial. Not made, endorsed or supported by Anthropic.

## Requirements

The image is always Fedora, whatever your distro. The host needs:

- Rootless podman 4 or newer
- A Wayland session (X11-only sessions are not supported)
- systemd with a user session, and the session D-Bus socket at `$XDG_RUNTIME_DIR/bus`
- A Secret Service provider for the login token (GNOME Keyring, KWallet, ...)
- xdg-desktop-portal, so links open in your host browser
- Optional: PipeWire (audio), `notify-send` (error popups)

Tested on Fedora Kinoite 45 (x86_64). Other distros should work if they meet the list above, but are untested.
Ubuntu 24.04+ restricts unprivileged user namespaces through AppArmor, which may break Claude's
Chromium sandbox inside the container.

## Files

| Path | What |
|---|---|
| `Containerfile`, `claude-desktop.asc`, `xdg-open` | The image (build context is this repo) |
| `folders.example` | Host folders mounted into the container; copy to `folders` and edit |
| `bin/claude-box` | Launcher: start, build, status, stop, shell |
| `applications/` | Desktop entries (**Claude**, **Claude (SSH agent)**), `claude://` handler |
| `systemd/` | `claude-box-build.timer`: rebuilds the image daily |
| `install.sh` | Links the above into `~`, sets the `claude://` handler, enables the timer |

## Setup

1. `cp folders.example folders` and list the folders Claude should see (`:ro` for read-only).
2. `./install.sh` (safe to re-run).
3. `claude-box build` (a few minutes; also copies the icon).
4. Start **Claude** and log in; the `claude://` login link is routed into the container.

## Use

| Launcher / command | SSH agent |
|---|---|
| **Claude** (`claude-box`) | off: no agent socket in the container |
| **Claude (SSH agent)** (`claude-box --ssh-agent`) | on: agent socket + `~/.ssh/config`, `conf.d`, `known_hosts` read-only; never the private keys |

- Switching needs a restart: quit Claude (tray icon → Quit), start the other launcher. Starting the other
  one while Claude runs gives a message instead.
- Updates: `claude-box-build.timer` rebuilds the image daily (new Claude Desktop + Fedora updates);
  it applies at the next start. By hand: `claude-box build`.
- `claude-box status` shows whether it runs and with or without agent; `claude-box stop`, `claude-box shell`.
- More folders: add a line to `folders`, restart Claude. Tools Claude should use in its Code tab go into `Containerfile`.
- Errors from the desktop launchers go to the journal: `journalctl --user -t claude-box-launcher`.

## Security

Not a hard sandbox. The container shares your session D-Bus (needed for the keyring, notifications and
opening links on the host), and a determined process can reach host services through it.
It keeps your files and SSH agent out of reach of normal use.

## License

MIT, see [LICENSE](LICENSE). `claude-desktop.asc` is Anthropic's public package signing key.
