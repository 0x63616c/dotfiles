#!/bin/sh
# SessionStart hook (shared plugin): when mac-memory-watch's state is fresh and shows memory warning or critical, tell
# Claude the Mac is short of memory and to hold off heavy work. Silent when normal, stale, or the watcher is missing.
watch="$HOME/.local/bin/mac-memory-watch"
[ -x "$watch" ] || exit 0
"$watch" hint 2>/dev/null || true
