#!/usr/bin/env bash
#
# Default applications that would otherwise be decided by accident.
#
# inode/directory -> Nautilus. kitty ships kitty-open.desktop claiming
# inode/directory (and text/*), and with no explicit default it sorts
# first in mimeinfo.cache, so "open this folder" from any app started a
# kitty window. Browsers made it look worse: Firefox's "show in folder"
# (opening a finished download) first asks org.freedesktop.FileManager1
# over D-Bus, which starts Nautilus, and when that reply is slow — a
# cold Nautilus takes a second or two to come up — it also launches the
# folder with the default handler. Result: a file manager *and* a
# terminal for one click. With Nautilus as the default, the fallback
# opens the same file manager ($mod+E) instead.
#
# Why a hook and not a tracked ~/.config/mimeapps.list: other apps write
# their own defaults into that file at install time (URL handlers, IDEs),
# so tracking it would dirty the repo and fight them. `xdg-mime default`
# edits only the one key, like hooks/75-k9s-skin.sh owns one k9s key.
#
# Idempotent: skips any type whose default is already right.

set -euo pipefail

command -v xdg-mime >/dev/null || { echo "xdg-mime missing (xdg-utils), skipping"; exit 0; }

# mime type -> desktop file
declare -A DEFAULTS=(
  [inode/directory]=org.gnome.Nautilus.desktop
)

for mime in "${!DEFAULTS[@]}"; do
  want=${DEFAULTS[$mime]}
  if [[ ! -e /usr/share/applications/$want && ! -e $HOME/.local/share/applications/$want ]]; then
    echo "  $want not installed, leaving $mime alone"
    continue
  fi
  if [[ $(xdg-mime query default "$mime") != "$want" ]]; then
    xdg-mime default "$want" "$mime"
    echo "  $mime -> $want"
  fi
done
