#!/bin/bash
# sudo ./uninstall.sh
[ "$(id -u)" = 0 ] || { echo "Run it as: sudo ./uninstall.sh"; exit 1; }
ID=io.github.m2kyungmin.awdl-auto
[ -n "$SUDO_USER" ] && launchctl bootout "gui/$(id -u "$SUDO_USER")/$ID.menu" 2>/dev/null
launchctl bootout system/$ID 2>/dev/null; sleep 2
rm -rf /Library/LaunchDaemons/$ID.plist /Library/LaunchAgents/$ID.menu.plist "/Library/Application Support/awdl-auto" /var/log/awdl-auto.log /var/run/awdl-auto.state
/sbin/ifconfig awdl0 up && echo "Removed. AWDL is on."
