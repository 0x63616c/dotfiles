#!/bin/sh
# Switchboard's build (README: Switchboard).
#   build.sh test      run the unit tests
#   build.sh install   build the app into ~/Applications/Switchboard.app and (re)start it
# Uses Xcode's toolchain whatever shell it runs from (a Nix dev shell's SDK cannot build SwiftUI).
set -eu
here="$(cd "$(dirname "$0")" && pwd)"
PATH=/usr/bin:/bin:/usr/sbin:/sbin
export PATH
unset SDKROOT DEVELOPER_DIR

case "${1:-}" in
  test) exec xcrun swift test --package-path "$here" ;;
  install) ;;
  *) echo "usage: $0 test|install" >&2; exit 2 ;;
esac

id=dev.0x63616c.switchboard
app="$HOME/Applications/Switchboard.app"
lsregister=/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister
running() { osascript -e "application id \"$id\" is running" 2>/dev/null | grep -q true; }

xcrun swift build --package-path "$here" -c release --product Switchboard
bin="$(xcrun swift build --package-path "$here" -c release --show-bin-path)"
stage="$(mktemp -d)/Switchboard.app"
mkdir -p "$stage/Contents/MacOS"
cp "$here/Info.plist" "$stage/Contents/Info.plist"
cp "$bin/Switchboard" "$stage/Contents/MacOS/Switchboard"
# A real identity keeps the code signature stable across rebuilds, so macOS remembers the permission to read
# Chrome's profile list; ad-hoc signing (no identity on this Mac) asks again after every build.
identity="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Developer ID Application: .*\)"/\1/p' | head -1)"
[ -n "$identity" ] || identity="$(security find-identity -v -p codesigning | sed -n 's/.*"\(Apple Development: .*\)"/\1/p' | head -1)"
codesign --force --sign "${identity:--}" "$stage"

if running; then
  osascript -e "tell application id \"$id\" to quit"
  tries=0
  while running; do
    tries=$((tries + 1))
    [ "$tries" -lt 50 ] || { echo "switchboard: the running app did not quit" >&2; exit 1; }
    sleep 0.1
  done
fi
mkdir -p "$HOME/Applications"
rm -rf "$app"
mv "$stage" "$app"
"$lsregister" -f "$app"
open -g "$app"
echo "Switchboard installed: $app"
