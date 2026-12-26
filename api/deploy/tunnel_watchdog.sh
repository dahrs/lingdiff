#!/usr/bin/env bash
# Restarts lingdiff-api-tunnel when its quick-tunnel URL stops answering (Cloudflare expires
# quick tunnels without killing cloudflared, so systemd's Restart= never fires).
# Run by lingdiff-api-tunnel-watchdog.timer; see api/README.md.
set -uo pipefail

UNIT=lingdiff-api-tunnel
GRACE_SECONDS=120   # a fresh tunnel's hostname can take a little while to resolve
TRIES=3

log() { echo "tunnel-watchdog: $*"; }

if ! systemctl --user is-active --quiet "$UNIT"; then
    log "$UNIT not active; leaving it to systemd"
    exit 0
fi

started=$(systemctl --user show "$UNIT" -p ActiveEnterTimestamp --value)
started_epoch=$(date -d "$started" +%s)
if (( $(date +%s) - started_epoch < GRACE_SECONDS )); then
    exit 0
fi

url=$(journalctl --user -u "$UNIT" --no-pager --since "$started" \
    | grep -oE 'https://[a-z0-9-]+\.trycloudflare\.com' | tail -1)

if [[ -n "$url" ]]; then
    for ((i = 1; i <= TRIES; i++)); do
        if curl -fsS -m 15 -o /dev/null "$url/health"; then
            exit 0
        fi
        sleep 20
    done
    log "$url/health failed $TRIES times"
else
    log "no tunnel URL in the log since $started"
fi

# Don't blame the tunnel for the Pi being offline.
if ! curl -fsS -m 15 -o /dev/null https://www.cloudflare.com/; then
    log "internet unreachable; not restarting"
    exit 0
fi

log "restarting $UNIT"
systemctl --user restart "$UNIT"
