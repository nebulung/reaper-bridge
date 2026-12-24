#!/bin/sh
# Send a Lua command file to reaper_bridge.lua running inside REAPER and print its report.
# Usage: ./send.sh command.lua [timeout seconds, default 30]
# The command must contain the line "-- project: <file name of the open project>".
set -eu
command_file=${1:?usage: ./send.sh command.lua [timeout seconds]}
timeout=${2:-30}
dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)/bridge
alive="$dir/alive.txt"
if [ ! -f "$alive" ]; then
  echo "bridge is not running (no alive.txt): run reaper_bridge.lua in REAPER"
  exit 2
fi
state=$(head -n 1 "$alive")
case "$state" in
  running*) ;;
  *) echo "bridge is stopped:"; cat "$alive"; exit 2 ;;
esac
now=$(date +%s)
modified=$(stat -c %Y "$alive" 2>/dev/null || stat -f %m "$alive")
age=$((now - modified))
if [ "$age" -gt 15 ]; then
  echo "bridge is not answering (alive.txt is ${age}s old; is REAPER open?)"
  exit 2
fi
id="$(date +%Y%m%d-%H%M%S)-$$"
in="$dir/inbox/$id.lua"
out="$dir/outbox/$id.txt"
mkdir -p "$dir/inbox" "$dir/outbox"
cp "$command_file" "$in.tmp"
mv "$in.tmp" "$in"
end=$((now + timeout))
while [ "$(date +%s)" -lt "$end" ]; do
  if [ -f "$out" ]; then cat "$out"; exit 0; fi
  sleep 0.2 2>/dev/null || sleep 1
done
rm -f "$in"
echo "no answer after ${timeout}s (if the command was still waiting, it was withdrawn)"
exit 1
