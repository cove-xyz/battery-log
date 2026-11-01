# battery-log

Samples the MacBook every 10 minutes and appends one CSV row to
`~/.local/state/battery-log/log.csv`: power source, charge %, raw/max mAh,
whole-system draw in mW (battery gauge `SystemLoad`), brightness, whether the
Mac was in use (input in the last 2 min or a display-sleep assertion such as
video), process count, and the 5 busiest apps by %CPU (helpers rolled up to
their `.app`).

Cost: ~0.5 s CPU per run. launchd does not wake a sleeping Mac for it.

    ./report.sh          # per-day drain %/hr and avg watts on battery, busiest apps

Install / uninstall:

    cp com.cove.battery-log.plist ~/Library/LaunchAgents/
    launchctl bootstrap gui/$(id -u) ~/Library/LaunchAgents/com.cove.battery-log.plist
    launchctl bootout gui/$(id -u)/com.cove.battery-log    # to stop
