# Dotfiles

Nix configuration for two hosts:

- `kanjiro`: Apple Silicon Mac with nix-darwin and Home Manager.
- `pi5`: Raspberry Pi 5 server with NixOS and Home Manager.

## Layout

| Path | Contents |
| --- | --- |
| `hosts/` | Settings for each host |
| `modules/common/` | Modules for both hosts |
| `modules/darwin/` | nix-darwin modules, all applied to `kanjiro` |
| `modules/server/` | NixOS service modules, all applied to `pi5` |
| `modules/home/lucas/` | Home Manager user modules |
| `modules/flake/` | Module exports, host configurations, formatter, and development shell |
| `windows/` | Shared agent workflows for Windows |
| `secrets/` | One sops file for each host |

Each directory under `modules/<class>/` is one module. A service module declares its own site, backup, monitors, and secrets.

## Mac

1. Install Nix with the [Nix installer](https://github.com/NixOS/nix-installer) and `--enable-flakes`, install [Homebrew](https://brew.sh), and sign in to the Mac App Store.
2. Put the sops age key in `~/.config/sops/age/keys.txt`.
3. Do the first activation:

   ```sh
   sudo nix run nix-darwin/master#darwin-rebuild -- switch --flake .#kanjiro
   ```

After the first activation:

```sh
sudo darwin-rebuild switch --flake .#kanjiro
```

## Raspberry Pi

```sh
git -C ~/ws/dotfiles pull --ff-only
nixos-rebuild switch --flake ~/ws/dotfiles#pi5 --sudo
```

## Windows

Install Git and Python 3.11 or later. Use a local NTFS checkout. Run this command in Windows PowerShell to install the skills, startup hooks and sign-in task.

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\windows\install.ps1
```

Edit skills in `skills/`. Commit and push your changes. To update a clean checkout before the next sign-in, run the same command with `sync.ps1`.

## Colmena

In `nix develop`, build a host over its SSH alias:

```sh
colmena apply build --on <host>
```

To switch, run this on the host:

```sh
colmena apply-local --sudo
```

## Secrets

```sh
sops edit secrets/<host>.yaml
```

A new installation has a new SSH host key. Put its age key in `.sops.yaml`, then run `sops updatekeys secrets/<host>.yaml`:

```sh
ssh-keyscan -t ed25519 <host> | ssh-to-age
```

## Development

`nix develop`, or direnv, gives the shell with Colmena and the secrets tools. Add new files to Git before a rebuild. Run `nix fmt` before a commit. CI runs the same check.
