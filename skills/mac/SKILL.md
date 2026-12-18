---
name: mac
description: Operate the user's Mac. Use before deleting, moving or replacing files outside a repository, working with disks, external drives or USB devices, running multi-step shell commands, removing apps or runtimes, or troubleshooting macOS itself.
---

# Mac

## Shell commands

The shell is zsh with GNU coreutils and findutils from Nix ahead of the macOS tools. `cp`, `stat`, `date`, `readlink`, `find` and `xargs` take GNU options, so `cp -X` and `stat -f` fail or mean something else. `make` is GNU Make and `getopt` comes from util-linux. `sed`, `awk` and `tar` are the macOS versions. Check with `type -a <tool>` before relying on an option that differs. Call `/bin/cp` or `/usr/bin/stat` when you need macOS behavior. Some Linux options are missing even from the Nix tools, such as `blkid -p`.

`ls` is an alias for `eza` with colors and icons. Use `/bin/ls` when reading or parsing its output.

`set -e` may have no effect in an agent's shell tool. Claude Code's Bash tool continues after a failed command. For steps that depend on each other, write a script that starts with `set -euo pipefail` and run it with `bash`.

The `java` on PATH is Apple's stub and has no runtime registered. Set `JAVA_HOME="$HOME/.local/share/java/jdk21"`.

## Delete or replace files

1. Inspect the target and confirm it is the one the user means.
2. Back it up where the user can find it, unless they declined a backup or the content is reproducible. Compare the copy with the original.
3. Stage the replacement beside the target and compare it with its source. Swap it in only after both comparisons pass.
4. Run these steps in one script that stops at the first failure. Report a missing backup before continuing.

## Disks and USB devices

- Identify the physical device again before every disk operation. Check its vendor, model, capacity, connection and partition layout. Disk identifiers change between connections.
- The built-in SD card reader reports its card as internal, so `diskutil list external physical` omits it. Use `diskutil list`.
- macOS blocks raw disk reads from an agent application even after an admin prompt. Give the user the command to run in Terminal with `sudo`. Do not ask for the password in chat.
- On FAT and exFAT volumes macOS stores extended attributes in `._*` files. After copying, delete only the ones beside the files you wrote.
- Run `sync` after writing. Eject with `diskutil eject <volume>` when the user asks, or give them the command.

### NTFS

TT NTFS Native provides write access. Enable it in System Settings > General > Login Items & Extensions > By Category > File System Extensions. Selecting it with `pluginkit` is not enough. If macOS mounted the volume with its own read-only driver, choose **Use This Driver** in the app.

Do not rely on `diskutil info` for these volumes. It has reported the wrong file system, and a writable volume when the mount was read-only. Use `mount` and the app's status.

A volume last used on Windows can mount read-only because its journal has pending operations. The app then offers **Replay Journal**. The [driver recommends](https://github.com/dr-kbadawi/ttntfs/blob/main/fskit/NTFS/MenuView.swift) mounting the disk on Windows and ejecting it safely there instead. **Close Journal** is a different action, for zero pending operations. For details, check `readOnly`, `journalSummary` and `journalPendingOps` in `~/Library/Group Containers/group.ch.techtag.ntfs/Library/Application Support/mount-status.json`. macOS may deny an agent access to that file.

## Apps and runtimes

- Homebrew and App Store apps are declared in the dotfiles at `modules/darwin/homebrew.nix`. Read it before installing or removing one.
- `brew install --cask --adopt` only creates a Caskroom symlink. To unregister an adopted cask, delete its Caskroom directory. `brew uninstall` deletes the app.
- `brew bundle check` reports pending App Store updates unless run with `--no-upgrade`.
- Before removing a Python installation, look for uv tool and project `pyvenv.cfg` files that point at it.

## Troubleshooting

If apps show question marks in the Dock or Cmd+Tab while Finder shows their icons, delete the global `AppleIconAppearanceTheme` key and restart `iconservicesagent` and Dock. Give icons time to refresh. The cause is unknown.
