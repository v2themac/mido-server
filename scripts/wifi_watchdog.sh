#!/bin/bash

# --- CONFIGURATION ---
IFACE="wlan0"
REMOTE_TARGET="8.8.8.8"
LOG_FILE="/var/log/wifi_watchdog.log"

# Thresholds
MAX_SOFT_RETRIES=2   # Try restarting radio after 2 failures (2 mins)
MAX_HARD_RETRIES=5   # Reboot after 5 failures (5 mins)

# Timers (seconds)
INTERVAL_NORMAL=180  # 3 minutes (Normal operation)
INTERVAL_PANIC=60    # 1 minute (Panic mode / Error state)

# --- FUNCTIONS ---

log_msg() {
    echo "\$(date '+%Y-%m-%d %H:%M:%S') - \$1" >> "\$LOG_FILE"
}

get_gateway() {
    ip route | grep default | awk '{print \$3}' | head -n 1
}

restart_radio() {
    log_msg "ACTION: Restarting Wi-Fi radio..."
    nmcli radio wifi off
    sleep 5
    nmcli radio wifi on
    sleep 10 # Wait for connection
}

# --- MAIN LOOP (DAEMON MODE) ---

log_msg "INFO: Watchdog daemon started. Interval: \${INTERVAL_NORMAL}s."
FAIL_COUNT=0

while true; do
    GATEWAY=\$(get_gateway)

    # 1. Check Gateway (Layer 2/3 Link)
    if [ -n "\$GATEWAY" ] && ping -c 1 -W 5 "\$GATEWAY" > /dev/null 2>&1; then

        # Gateway is alive, check Internet (optional, but good for logging)
        # Note: We don't reboot if only Internet is down, just log it.
        if ! ping -c 1 -W 5 "\$REMOTE_TARGET" > /dev/null 2>&1; then
             log_msg "WARN: Gateway reachable, but Internet (\$REMOTE_TARGET) is down."
        fi

        # SUCCESS: Reset counters and sleep for 3 minutes
        if [ "\$FAIL_COUNT" -gt 0 ]; then
            log_msg "INFO: Connectivity restored. Counters reset."
        fi
        FAIL_COUNT=0
        sleep "\$INTERVAL_NORMAL"

    else
        # FAILURE: Gateway unreachable
        FAIL_COUNT=\$((FAIL_COUNT + 1))
        log_msg "ERROR: Gateway unreachable. Failure count: \$FAIL_COUNT"

        # Escalation Logic
        if [ "\$FAIL_COUNT" -eq "\$MAX_SOFT_RETRIES" ]; then
            # Level 1: Soft Fix (Toggle Radio)
            restart_radio
        elif [ "\$FAIL_COUNT" -ge "\$MAX_HARD_RETRIES" ]; then
            # Level 2: Hard Fix (Safe Reboot)
            log_msg "CRITICAL: Max failures reached. Initiating safe reboot sequence."

            # Execute the custom safe-reboot script
            # This handles Docker/Tailscale shutdown gracefully
            /usr/local/bin/safe-reboot

            exit 0
        fi

        # PANIC MODE: Sleep for only 1 minute before next check
        sleep "\$INTERVAL_PANIC"
    fi
done
