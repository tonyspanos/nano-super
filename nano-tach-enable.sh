#!/bin/bash
# nano-tach-enable.sh - Make "echo 1 > /sys/class/hwmon/hwmon1/tach_enable"
# persistent across reboots via a systemd oneshot unit.
#
# The hwmon index can change between boots, so the unit looks up whichever
# hwmon device exposes tach_enable instead of hardcoding hwmon1.
#
# Usage: sudo ./nano-tach-enable.sh [--remove]
set -euo pipefail

UNIT=/etc/systemd/system/tach-enable.service

[ "$(id -u)" = 0 ] || { echo "error: run as root" >&2; exit 1; }

if [ "${1:-}" = "--remove" ]; then
    systemctl disable --now tach-enable.service 2>/dev/null || true
    rm -f "$UNIT"
    systemctl daemon-reload
    echo "removed tach-enable.service"
    exit 0
fi

cat > "$UNIT" <<'EOF'
[Unit]
Description=Enable fan tachometer (hwmon tach_enable)
After=sysinit.target

[Service]
Type=oneshot
RemainAfterExit=yes
ExecStart=/bin/sh -c 'for f in /sys/class/hwmon/hwmon*/tach_enable; do [ -e "$f" ] && echo 1 > "$f"; done'

[Install]
WantedBy=multi-user.target
EOF

systemctl daemon-reload
systemctl enable --now tach-enable.service
echo "installed and started tach-enable.service"
grep . /sys/class/hwmon/hwmon*/tach_enable
