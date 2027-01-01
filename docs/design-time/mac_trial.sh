#!/bin/bash
# Development only. The trial of docs/design-time/MAC-TRIAL.md, which says what the Mac's owner does.
#   mac_trial.sh start          the sitting: signs, starts, leads through it, ends by itself after 10 minutes at the latest
#   mac_trial.sh start switch   the same, with the login window of fast user switching instead of the lock
#   mac_trial.sh stop           ends it at once
#   mac_trial.sh remove         takes away everything, except the report and the log in out/
#   mac_trial.sh build          compiles, and signs if the Keychain is open. Asks for nothing
#   mac_trial.sh selftest       every step with a made-up computer. Shows nothing, presses nothing, asks for nothing
set -uo pipefail
here=$(cd "$(dirname "$0")" && pwd)
out="$here/../../out"
mkdir -p "$out" && out=$(cd "$out" && pwd)
id=com.hortonsoftware.bloodmoon.trial
app="$out/Bloodmoon Trial.app"
exe="$app/Contents/MacOS/bloodmoon-trial"
dir="$HOME/Library/Application Support/bloodmoon-trial"
job="gui/$(id -u)/$id.host"
log="$out/mac-trial-log.txt"

compile() {
  /usr/bin/clang -O2 -fobjc-arc -Wall -mmacosx-version-min=15.0 "$here/mac_trial.m" -o "$out/mac_trial" -framework AppKit \
    -framework ScreenCaptureKit -framework ServiceManagement -framework IOKit -framework Security -framework CoreMedia -framework CoreVideo || return 1
  rm -rf "$app"
  mkdir -p "$app/Contents/MacOS" "$app/Contents/Library/LaunchAgents"
  cp "$out/mac_trial" "$exe"
  cat > "$app/Contents/Info.plist" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>CFBundleIdentifier</key><string>$id</string>
<key>CFBundleName</key><string>Bloodmoon Trial</string>
<key>CFBundleExecutable</key><string>bloodmoon-trial</string>
<key>CFBundlePackageType</key><string>APPL</string>
<key>CFBundleShortVersionString</key><string>1</string>
<key>CFBundleVersion</key><string>1</string>
<key>LSMinimumSystemVersion</key><string>15.0</string>
<key>LSUIElement</key><true/>
</dict></plist>
END
  # As section 2 of docs/MACHOST.md has it. ExitTimeOut is shorter than launchd's own 20 seconds, so that the sitting is.
  cat > "$app/Contents/Library/LaunchAgents/$id.host.plist" <<END
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0"><dict>
<key>Label</key><string>$id.host</string>
<key>BundleProgram</key><string>Contents/MacOS/bloodmoon-trial</string>
<key>ProgramArguments</key><array><string>bloodmoon-trial</string><string>host</string></array>
<key>RunAtLoad</key><true/>
<key>KeepAlive</key><dict><key>SuccessfulExit</key><false/></dict>
<key>ExitTimeOut</key><integer>5</integer>
</dict></plist>
END
  plutil -lint -s "$app/Contents/Info.plist" "$app/Contents/Library/LaunchAgents/$id.host.plist"
}

# Permissions hang on the signature, so only a real one will do. Nothing is unlocked, made or exported here.
sign() {
  local who
  who=$(security find-identity -v -p codesigning | sed -n 's/^ *[0-9]*) \([0-9A-F]\{40\}\) "Developer ID Application: .*/\1/p' | head -1)
  [ -n "$who" ] || { echo "No \"Developer ID Application\" certificate in the Keychain. Without it nothing here means anything." >&2; return 1; }
  codesign --force --options runtime --timestamp=none --identifier "$id" --sign "$who" "$app" && codesign --verify --strict "$app"
}
signed() { codesign --verify --strict -R="anchor apple generic and identifier \"$id\" and certificate leaf[subject.OU] exists" "$app" 2>/dev/null; }

fact() { sed -n "s/^$1=//p" "$dir/facts.txt" 2>/dev/null | tail -1; }
wait_for() { local i=0; while [ $i -lt $(($1 * 4)) ]; do [ -n "$(fact "$2")" ] && return 0; sleep 0.25; i=$((i + 1)); done; return 1; }
running() { pgrep -f "^$exe (host|helper)|^bloodmoon-trial host$" > /dev/null; }
at_the_mac() { [ "$(launchctl managername)" = Aqua ] || { echo "Start this in the Terminal at the Mac itself, not over ssh." >&2; exit 1; }; }
off() { open -n -g -W -a "$app" --args off "$dir" "$job"; }

finish() {
  trap '' INT TERM HUP
  [ "$(fact finished)" = yes ] || touch "$dir/stop"
  [ "$(fact finished)" = yes ] || { local i=0; while running && [ $i -lt 40 ]; do sleep 0.25; i=$((i + 1)); done; }
  off
  sleep 5  # the helper lets go, and the other one shows whether it lives
}
report() { { "$out/mac_trial" report "$dir"; echo; echo "---- facts"; cat "$dir/facts.txt"; echo; echo "---- log"; cat "$dir/log.txt"; } > "$log" 2>/dev/null; }
ask() { # NAME QUESTION ALLOWED
  local a=""
  while :; do read -r -p "$2 " a || a="?"; case "$a" in $3) break ;; esac; done
  echo "$1=$a" >> "$dir/facts.txt"
}

start() {
  at_the_mac
  if running; then echo "It is running already. mac_trial.sh stop ends it." >&2; exit 1; fi
  [ -x "$exe" ] && ! [ "$here/mac_trial.m" -nt "$exe" ] || compile || exit 1
  signed || { echo "Signing. If macOS asks for the Keychain's password for codesign, give it and press Allow."; sign || exit 1; }
  rm -rf "$dir"; (umask 077; mkdir -p "$dir"); : > "$dir/say.txt"; : > "$dir/facts.txt"
  echo
  echo "Save your work. Have docs/design-time/MAC-TRIAL.md open on another device, for while the Mac is locked."
  echo "Control+C here ends it at any time."
  read -r -p "Press Return to begin. " _ || exit 1
  [ "${1:-}" = switch ] && touch "$dir/switch"
  echo $(($(date +%s) + 600)) > "$dir/deadline"
  trap 'echo; echo "Ending."; finish; report; echo "It is over. $log"; exit 1' INT TERM HUP
  open -n -g -W -a "$app" --args window "$dir" "$job"
  if [ "$(fact register)" != yes ] && [ "$(fact agent_status)" != 2 ]; then echo "launchd didn't take it: $(fact register)"; finish; report; echo "$log"; exit 1; fi
  local said=0 opened=0 n end=$(($(date +%s) + 620))
  while [ "$(date +%s)" -lt $end ] && [ -z "$(fact finished)" ]; do
    n=$(wc -l < "$dir/say.txt")
    if [ "$n" -gt $said ]; then echo; sed -n "$((said + 1)),${n}p" "$dir/say.txt"; said=$n; fi
    n=$(grep -c '^pane=' "$dir/facts.txt")
    if [ "$n" -gt $opened ]; then
      opened=$n
      case "$(fact pane)" in
        screen) open "x-apple.systempreferences:com.apple.preference.security?Privacy_ScreenCapture"; open -g -R "$app" ;;
        keys) open "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility"; open -g -R "$app" ;;
        login) open "x-apple.systempreferences:com.apple.LoginItems-Settings.extension" ;;
      esac
    fi
    sleep 0.25
  done
  echo; echo "Last step, nothing to do."
  finish
  n=$(wc -l < "$dir/say.txt"); [ "$n" -gt $said ] && sed -n "$((said + 1)),${n}p" "$dir/say.txt"
  trap - INT TERM HUP
  echo; echo "Six questions. The settings may stay open for the first two."
  ask own_screen_entries "How many lines of Bloodmoon Trial are under Screen & System Audio Recording? (number, or ?)" '[0-9?]'
  ask own_keys_entries "And under Accessibility, or Device Control and Data Access? (number, or ?)" '[0-9?]'
  ask own_plus "Did you have to add it with +? (y, n or ?)" '[yn?]'
  ask own_dots "On the lock screen: did dots appear in the password field by themselves? (y, n or ?)" '[yn?]'
  ask own_dark "On the lock screen: did the screen go dark and come back by itself? (y, n or ?)" '[yn?]'
  ask own_question "Did macOS ask something that the sheet doesn't name? (y, n or ?)" '[yn?]'
  report
  echo; "$out/mac_trial" report "$dir"
  if running; then echo "STILL RUNNING: $(pgrep -lf bloodmoon-trial). It tries to let go of a key, for 90 seconds at most."; else echo "IT IS OVER. Nothing of it runs any more."; fi
  echo "All of this is in $log"
  echo "Take it away again with: $here/mac_trial.sh remove"
}

remove() {
  if [ -d "$dir" ] && [ "$(launchctl managername)" != Aqua ]; then at_the_mac; fi
  if [ -d "$dir" ] && [ -x "$exe" ]; then
    touch "$dir/stop"; finish
    report
    for s in ScreenCapture Accessibility PostEvent ListenEvent; do tccutil reset $s $id > /dev/null 2>&1 || echo "macOS didn't take back $s for $id. If Bloodmoon Trial is still in the settings, take it out with the minus sign."; done
  fi
  if running; then echo "Something of it still runs, so nothing was deleted:"; pgrep -lf bloodmoon-trial; exit 1; fi
  [ -d "$app" ] && /System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -u "$app" > /dev/null 2>&1
  rm -rf "$dir" "$app" "$out/mac_trial" "$out/mac-trial-selftest"
  if launchctl print "$job" > /dev/null 2>&1; then echo "launchd still knows it. Switch Bloodmoon Trial off under General, Login Items."; exit 1; fi
  echo "Gone.$([ -f "$log" ] && echo " Left: $log")"
}

# ---- A made-up computer. launchd is the real one, with a job that has no file.
selftest() {
  compile || exit 1
  "$exe" selftest || exit 1
  local bad=0 domain label root="$out/mac-trial-selftest"
  label="$id.selftest.$$"
  domain="gui/$(id -u)"  # also over ssh
  rm -rf "$root"
  want() { if [ "$2" = "$3" ]; then echo "ok      $1"; else echo "FAILED  $1: $2, not $3"; bad=1; fi; }
  begin() { dir="$root/$1"; mkdir -p "$dir/sim"; echo $(($(date +%s) + $2)) > "$dir/deadline"; : > "$dir/facts.txt"; : > "$dir/say.txt"; launchctl submit -l "$label" -- "$exe" host "$dir" "$domain/$label" dry; }
  mine() { pgrep -f "^$exe (host|helper|mate) $dir " | wc -l | tr -d ' '; }
  none() { local i=0; while [ "$(mine)" != 0 ] && [ $i -lt $(($1 * 4)) ]; do sleep 0.25; i=$((i + 1)); done; mine; }
  trap 'launchctl remove "$label" 2>/dev/null' EXIT

  begin whole 300
  wait_for 20 pane; sleep 2; touch "$dir/sim/screen"
  while [ "$(fact pane)" != keys ]; do sleep 0.25; [ -e "$dir/deadline" ] || break; [ "$(date +%s)" -lt "$(cat "$dir/deadline")" ] || break; done
  sleep 1; touch "$dir/sim/post"
  wait_for 90 step_away; sleep 4; touch "$dir/sim/locked"
  wait_for 60 away_dark_after; rm -f "$dir/sim/locked"
  wait_for 30 step_revoke; sleep 4; rm -f "$dir/sim/post"
  wait_for 20 revoke_let_go_without; touch "$dir/sim/post"
  wait_for 60 finished; sleep 1
  want "it came to its end" "$(fact finished)" yes
  want "Shift is down while the host hangs" "$(ls "$dir/sim" | grep -c '^key-56$')" 1
  launchctl remove "$label"
  want "nothing of it runs any more" "$(none 40)" 0
  want "nothing is down" "$(ls "$dir/sim" | grep -c '^key-')" 0
  want "the helper outlived a kill" "$(fact helper_outlived_1)" yes
  want "the helper found Shift down and let go" "$(fact helper_found_1) $(fact helper_let_go_1)" "down up"
  want "the helper outlived the end of a host that hangs" "$(fact helper_outlived_2) $(fact helper_let_go_2)" "yes up"
  echo "        without a process group of its own it outlived the kill: $(fact mate_outlived_1), the end of the job: $(fact mate_outlived_2)"
  want "without the permission Shift stayed down, and then went up" "$(fact revoke_let_go_without), $(fact given_let_go)" "still down, up"
  want "x was typed three times" "$(grep -c '^7 down' "$dir/sim/posted")" 3
  want "only the three keys" "$(grep -vcE '^(56|62|7) (down|up)$' "$dir/sim/posted")" 0
  open -n -g -W -a "$app" --args window "$dir" x dry; "$exe" off "$dir" x dry
  want "the window's part starts through the system and ends" "$(fact window)" "screen yes, keys yes"
  echo own_dots=y >> "$dir/facts.txt"
  want "every question has an answer" "$("$exe" report "$dir" | grep -c 'ANSWER:.*\(NOT ANSWERED\|not reached\)')" 0

  label="$id.selftest.$$.b"; begin late 25; touch "$dir/sim/screen" "$dir/sim/post"
  wait_for 25 finished
  want "the time runs out: it ends" "$(fact finished)" early
  launchctl remove "$label"
  want "and nothing runs" "$(none 20)" 0
  want "and nothing is down" "$(ls "$dir/sim" | grep -c '^key-')" 0

  label="$id.selftest.$$.c"; begin stop 300; touch "$dir/sim/screen" "$dir/sim/post"
  wait_for 90 step_away; sleep 1
  want "Control is held, waiting for the lock" "$(ls "$dir/sim" | grep -c '^key-62$')" 1
  touch "$dir/stop"; wait_for 10 finished
  want "stop: it lets go and ends" "$(none 10) $(ls "$dir/sim" | grep -c '^key-')" "0 0"
  launchctl remove "$label"

  # Started by hand from here, with nobody who would end it: the helper's own limit.
  begin_by_hand() { dir="$root/$1"; mkdir -p "$dir/sim"; : > "$dir/facts.txt"; echo $(($(date +%s) + $2)) > "$dir/deadline"; for s in ${4:-screen post}; do touch "$dir/sim/$s"; done; echo "restarted=$(date +%s)" > "$dir/facts.txt"; for s in ${3:-kill dark away revoke}; do echo "step_$s=begun" >> "$dir/facts.txt"; done; "$exe" host "$dir" none/none dry & }
  begin_by_hand hung 12
  wait_for 10 finished; sleep 0.5
  want "a host that hangs holds Shift" "$(ls "$dir/sim" | grep -c '^key-56$')" 1
  want "the helper ends it after its time, and lets go" "$(none 40) $(ls "$dir/sim" | grep -c '^key-')" "0 0"

  # A system whose state never shows our keys.
  begin_by_hand blind 30 "kill dark revoke" "screen post blind"
  wait_for 20 step_away; sleep 1; touch "$dir/sim/locked"; wait_for 15 away_let_go; sleep 1; n=$(grep -c '^62 up$' "$dir/sim/posted"); rm "$dir/sim/locked"
  wait_for 20 finished
  want "what was let go of under the lock is let go of once more after it" "$(($(grep -c '^62 up$' "$dir/sim/posted") - n))" 1
  printf 'revoked=yes\nrevoke_state=session up\ngiven_back=yes\ngiven_state=session up\n' >> "$dir/facts.txt"
  want "a state that doesn't show our keys answers nothing about them" "$("$exe" report "$dir" | grep -c "ANSWER: NOT ANSWERED, the session's state doesn't show our keys")" 3
  want "and nothing of it runs any more" "$(none 60)" 0

  # Held back by a missing permission until its helper is gone.
  begin_by_hand alone 60 "kill dark revoke" post; sleep 1
  pkill -KILL -f "^$exe helper $dir "; touch "$dir/sim/screen"; wait_for 20 step_away; sleep 1
  want "without the helper nothing is pressed" "$(cat "$dir/sim/posted" 2>/dev/null | grep -c down)" 0
  touch "$dir/stop"; want "and it ends" "$(none 20)" 0

  dir="$root/never"; mkdir -p "$dir/sim"
  "$exe" host "$dir" none/none dry; want "without a start by the owner the host does nothing" "$? $(ls "$dir" | tr '\n' ' ')" "0 sim "
  echo $(($(date +%s) + 9000)) > "$dir/deadline"; "$exe" host "$dir" none/none dry; want "nor with an end that is too far away" "$? $(ls "$dir" | tr '\n' ' ')" "0 deadline sim "
  exit $bad
}

case "${1:-}" in
  build) compile && { sign || echo "Compiled, not signed. \`start\` signs it, at the Mac."; } ;;
  start) start "${2:-}" ;;
  stop) [ -d "$dir" ] && touch "$dir/stop"; sleep 3; if running; then echo "Something still runs: $(pgrep -lf bloodmoon-trial)"; exit 1; fi; echo "Stopped." ;;
  remove) remove ;;
  selftest) selftest ;;
  *) sed -n '2,9s/^# \{0,1\}//p' "$0"; exit 2 ;;
esac
