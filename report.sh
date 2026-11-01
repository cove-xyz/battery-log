#!/bin/bash
# Summarise ~/.local/state/battery-log/log.csv: per-day drain on battery, average watts,
# and which apps were busiest while unplugged.
set -u
LOG="$HOME/.local/state/battery-log/log.csv"
[ -f "$LOG" ] || { echo "no log yet at $LOG"; exit 1; }

echo "Per day, on battery while in use:"
awk -F, 'NR>1 && $2=="BATT" && $8==1 {
  split($1, dt, " "); d=dt[1]
  cmd="date -j -f \"%Y-%m-%d %H:%M:%S\" \"" $1 "\" +%s"; cmd | getline s; close(cmd)
  if (prev_s && s-prev_s <= 900 && prev_src=="BATT" && prev_d==d) {
    drop[d] += prev_pct - $3; hrs[d] += (s-prev_s)/3600
  }
  w[d] += $6; n[d]++
  prev_s=s; prev_pct=$3; prev_src=$2; prev_d=d
}
$2!="BATT" || $8!=1 { prev_s=0 }
END {
  for (d in n) {
    rate = hrs[d] > 0 ? drop[d]/hrs[d] : 0
    printf "  %s  %4.1fh sampled  avg %5.1f W  drain %4.1f%%/hr  => ~%s from full\n",
      d, hrs[d], w[d]/n[d]/1000, rate, (rate>0 ? sprintf("%.1fh", 100/rate) : "n/a")
  }
}' "$LOG" | sort

echo
echo "Busiest apps while on battery (summed %CPU across samples; 100 = one core for one sample):"
awk -F, 'NR>1 && $2=="BATT" {
  t=$0; sub(/^[^"]*"/, "", t); sub(/"$/, "", t)
  n=split(t, items, ";")
  for (i=1; i<=n; i++) { k=items[i]; c=k; sub(/.*:/, "", c); sub(/:[0-9]+$/, "", k); a[k]+=c }
} END { for (k in a) printf "  %6d  %s\n", a[k], k }' "$LOG" | sort -rn | head -15

echo
tail -1 "$LOG" | awk -F, '{ printf "Battery max capacity: %s of 6075 mAh design (%.0f%%)\n", $5, $5*100/6075 }'
