#!/bin/bash
# One sample of battery + system power + busiest apps, appended as a CSV row.
# Run by launchd every 10 minutes (com.cove.battery-log). Costs ~0.5s CPU per run (~3s/hour).
set -u
export PATH=/usr/bin:/bin:/usr/sbin:/sbin

STATE_DIR="$HOME/.local/state/battery-log"
LOG="$STATE_DIR/log.csv"
mkdir -p "$STATE_DIR"
[ -f "$LOG" ] || echo "ts,source,pct,raw_mah,max_mah,system_mw,brightness_pct,in_use,procs,top_apps" > "$LOG"

ioreg_bat=$(ioreg -rn AppleSmartBattery -w0)
field() { echo "$ioreg_bat" | grep -oE "\"$1\"=[0-9]+" | head -1 | cut -d= -f2; }

pct=$(field CurrentCapacity)
raw=$(field AppleRawCurrentCapacity)
maxc=$(field AppleRawMaxCapacity)
sysmw=$(field SystemLoad)   # whole-machine draw in milliwatts, as reported by the battery gauge

if pmset -g batt | head -1 | grep -q "AC Power"; then source=AC; else source=BATT; fi

b=$(ioreg -lw0 | grep -oE '"brightness"=\{[^}]*\}' | head -1 | grep -oE '"value"=[0-9]+' | cut -d= -f2)
bright=$(( ${b:-0} * 100 / 65536 ))

# "In use": keyboard/trackpad touched in the last 2 min, or something (e.g. video) holding the display awake.
idle_ns=$(ioreg -c IOHIDSystem -w0 | grep -oE '"HIDIdleTime" ?= ?[0-9]+' | head -1 | grep -oE '[0-9]+$')
disp_hold=$(pmset -g assertions | awk '$1=="PreventUserIdleDisplaySleep"{print $2; exit}')
if [ $(( ${idle_ns:-999999999999} / 1000000000 )) -lt 120 ] || [ "${disp_hold:-0}" -gt 0 ]; then disp=1; else disp=0; fi

procs=$(ps -A | wc -l | tr -d ' ')

# Top 5 apps by recent %CPU, grouped by .app bundle so helper processes roll up.
top=$(ps -Ao %cpu=,comm= | awk '
  { cpu=$1; $1=""; p=substr($0,2)
    if (match(p, /\/[^\/]+\.app\//)) name=substr(p, RSTART+1, RLENGTH-6)
    else { n=split(p, parts, "/"); name=parts[n] }
    a[name]+=cpu }
  END { for (k in a) if (a[k]>=1) printf "%.0f %s\n", a[k], k }' \
  | sort -rn | head -5 | awk '{c=$1; $1=""; printf "%s%s:%s", (NR>1?";":""), substr($0,2), c}' | tr ',' ' ')

echo "$(date '+%Y-%m-%d %H:%M:%S'),$source,$pct,$raw,$maxc,$sysmw,$bright,$disp,$procs,\"$top\"" >> "$LOG"
