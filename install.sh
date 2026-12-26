#!/bin/bash
# On the Mac that is being driven:  ./build.sh && sudo ./install.sh
set -e
cd "$(dirname "$0")"
[ "$(id -u)" = 0 ] && [ -n "$SUDO_USER" ] && [ "$SUDO_USER" != root ] || { echo "Run it as: sudo ./install.sh"; exit 1; }
[ -d "build/AWDL Auto.app" ] || { echo "Run ./build.sh first (without sudo)"; exit 1; }
HOMEDIR=$(dscl . -read "/Users/$SUDO_USER" NFSHomeDirectory | sed 's/^NFSHomeDirectory: *//')
LOG="$HOMEDIR/Library/Logs/TwinDesk/TwinDesk.log"
[ -f "$LOG" ] || { echo "TwinDesk's log isn't there: $LOG"; exit 1; }
ID=io.github.m2kyungmin.awdl-auto; DIR="/Library/Application Support/awdl-auto"; LOGOUT=/var/log/awdl-auto.log
D=/Library/LaunchDaemons/$ID.plist; A=/Library/LaunchAgents/$ID.menu.plist; UIDN=$(id -u "$SUDO_USER")

# an earlier version, and the first one this grew out of
launchctl bootout "gui/$UIDN/$ID.menu" 2>/dev/null || true
launchctl bootout system/$ID 2>/dev/null || true
launchctl bootout system/local.twindesk-awdl-auto 2>/dev/null || true
sleep 2
rm -f /Library/LaunchDaemons/local.twindesk-awdl-auto.plist /usr/local/libexec/twindesk-awdl-auto /var/log/twindesk-awdl-auto.log

rm -rf "$DIR"; install -d -o root -g wheel -m 755 "$DIR"
install -o root -g wheel -m 755 awdl-auto "$DIR/awdl-auto"
cp -R "build/AWDL Auto.app" "$DIR/"; chown -R root:wheel "$DIR"; chmod -R go-w "$DIR"

plist() { # file, then PlistBuddy commands
  rm -f "$1"; local f="$1"; shift
  for c in "$@"; do /usr/libexec/PlistBuddy -c "$c" "$f" >/dev/null; done
  chown root:wheel "$f"; chmod 644 "$f"; plutil -lint "$f"
}
plist "$D" "Add :Label string $ID" "Add :ProgramArguments array" "Add :ProgramArguments:0 string $DIR/awdl-auto" \
  "Add :ProgramArguments:1 string $LOG" "Add :ProgramArguments:2 string $HOMEDIR/Library/Application Support/awdl-auto/keep-on" \
  "Add :ProgramArguments:3 string 60" "Add :RunAtLoad bool true" "Add :KeepAlive bool true" "Add :ThrottleInterval integer 10" \
  "Add :StandardOutPath string $LOGOUT" "Add :StandardErrorPath string $LOGOUT"
plist "$A" "Add :Label string $ID.menu" "Add :ProgramArguments array" \
  "Add :ProgramArguments:0 string $DIR/AWDL Auto.app/Contents/MacOS/awdl-auto-menu" "Add :RunAtLoad bool true" \
  "Add :KeepAlive bool true" "Add :LimitLoadToSessionType string Aqua"
launchctl bootstrap system "$D"
launchctl bootstrap "gui/$UIDN" "$A" || echo "The menu bar icon appears after you log in again."
sleep 2; launchctl print system/$ID | grep -E "^	state ="
echo "Installed. What it does: $LOGOUT"
