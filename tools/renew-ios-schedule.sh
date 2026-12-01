#!/bin/zsh
# Keeps a self-signed iPhone app from expiring: runs tools/reinstall-ios.sh --scheduled every 3 hours while you are
# logged in on this Mac. Each run does nothing until the app's signing profile is near expiry; then, once the iPhone is
# unlocked on this Mac's Wi-Fi (or on the cable), it renews and reinstalls the app (its data and pairing are kept).
#   tools/renew-ios-schedule.sh install   set it up (or update it after moving the repository)
#   tools/renew-ios-schedule.sh status    whether it is set up, and the last runs from the log
#   tools/renew-ios-schedule.sh remove    stop and remove it
# Needs what tools/reinstall-ios.sh needs (docs/BUILD.md): Xcode signed in, ios/Config/Local.xcconfig, and
# TETHER_IOS_DEVICE in tools/local.env when Xcode knows more than one device. Uses only launchd; nothing leaves this Mac.

ROOT=${0:A:h:h}
LABEL=app.tether.renew-ios
PLIST="$HOME/Library/LaunchAgents/$LABEL.plist"
LOG="$HOME/Library/Logs/tether-reinstall.log"
DOMAIN="gui/$(id -u)"

case ${1:-status} in
  install)
    mkdir -p "${PLIST:h}" "${LOG:h}"
    cat > "$PLIST" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
  <key>Label</key><string>$LABEL</string>
  <key>ProgramArguments</key>
  <array><string>/bin/zsh</string><string>$ROOT/tools/reinstall-ios.sh</string><string>--scheduled</string></array>
  <key>StartInterval</key><integer>10800</integer>
  <key>RunAtLoad</key><true/>
  <key>EnvironmentVariables</key>
  <dict><key>PATH</key><string>/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin</string></dict>
  <key>StandardOutPath</key><string>$LOG</string>
  <key>StandardErrorPath</key><string>$LOG</string>
  <key>ProcessType</key><string>Background</string>
</dict>
</plist>
EOF
    plutil -lint -s "$PLIST" || { print -u2 "The schedule file is not valid: $PLIST"; exit 1; }
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null
    launchctl bootstrap "$DOMAIN" "$PLIST" || { print -u2 "launchctl could not load $PLIST"; exit 1; }
    print "Scheduled: every 3 hours (and now). Log: $LOG"
    ;;
  status)
    if launchctl print "$DOMAIN/$LABEL" >/dev/null 2>&1; then
      print "Scheduled ($PLIST)."
      launchctl print "$DOMAIN/$LABEL" | grep -E '^\s*(state|runs|last exit code) =' | sed 's/^[[:space:]]*/  /'
    else
      print "Not scheduled. Set it up with: tools/renew-ios-schedule.sh install"
    fi
    [[ -f "$LOG" ]] && { print "Last runs:"; grep -E 'run start|scheduled:|OK:|FAILED:' "$LOG" | tail -6 | sed 's/^/  /'; }
    ;;
  remove)
    launchctl bootout "$DOMAIN/$LABEL" 2>/dev/null
    rm -f "$PLIST"
    print "Removed."
    ;;
  *)
    print -u2 "usage: tools/renew-ios-schedule.sh install | status | remove"; exit 2 ;;
esac
