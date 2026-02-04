#!/bin/bash

# --- Settings ---
LED_G="/sys/class/leds/green:indicator"
LED_B="/sys/class/leds/blue:indicator"
LED_R="/sys/class/leds/white:indicator" 

BAT_CAP="/sys/class/power_supply/qcom-battery/capacity"
BAT_STAT="/sys/class/power_supply/qcom-battery/status"
BAT_CURRENT="/sys/class/power_supply/qcom-battery/current_now" # Added for verification

# Charge control
USB_LIMIT="/sys/class/power_supply/qcom-smbchg-usb/input_current_limit"

# --- Current ---
# 1.5A - stable max current input for Mido
CHARGE_CURRENT=1500000
# 100 μA of idle keeps the port awake
IDLE_CURRENT=100

# Smart Battery settings
STOP_CHARGE_AT=80
START_CHARGE_AT=75
CRITICAL_LEVEL=65
STATUS_FILE="/dev/shm/led_current_mode"

reset_leds() {
    echo 0 > "$LED_G/brightness"
    echo 0 > "$LED_B/brightness"
    echo 0 > "$LED_R/brightness"
}

# --- Function 1: Brain ---
monitor_loop() {
    while true; do
        # 1. Data collection
        CAPACITY=$(cat "$BAT_CAP")
        STATUS=$(cat "$BAT_STAT")
        CURRENT_LIMIT=$(cat "$USB_LIMIT")
        
        # --- SMART BATTERY ---
        
        # Logic 1: SHUTDOWN TIME
        # If charged more than needed and current is higher than idle
        if [ "$CAPACITY" -ge "$STOP_CHARGE_AT" ] && [ "$CURRENT_LIMIT" -gt "$IDLE_CURRENT" ]; then
            echo "$IDLE_CURRENT" > "$USB_LIMIT"
        
        # Logic 2: TIME TO CHARGE
        elif [ "$CAPACITY" -le "$START_CHARGE_AT" ]; then
            # Charging starts if:
            # 1. Actual charge current is wrong (e.g. not equal to CHARGE_CURRENT)
            # 2. OR if status is "Discharging" (means controller is stuck, even if limit is correct)
            
            if [ "$CURRENT_LIMIT" -ne "$CHARGE_CURRENT" ] || [ "$STATUS" = "Discharging" ]; then
                echo "$CHARGE_CURRENT" > "$USB_LIMIT"
                
                # "Double tap" for reliable controller wake-up
                sleep 1
                echo "$CHARGE_CURRENT" > "$USB_LIMIT"
            fi
        fi
        # ------------------------------------------

        # Verifying Pi-hole
        PIHOLE_OK=$(sudo docker ps | grep -q "pihole/" && echo 1 || echo 0)
        # Verifying Wi-Fi
        WIFI_OK=$(ip link show wlan0 | grep -q "state UP" && echo 1 || echo 0)
        # Verifying internet connection
        NET_OK=$(ping -c 1 -W 1 8.8.8.8 > /dev/null 2>&1 && echo 1 || echo 0)

        # 2. DETERMINING LED MODE
        if [ "$STATUS" = "Discharging" ] && [ "$CAPACITY" -lt "$CRITICAL_LEVEL" ] && [ "$WIFI_OK" -eq 0 ]; then
            echo "CRITICAL_NO_WIFI" > "$STATUS_FILE"
        elif [ "$STATUS" = "Discharging" ] && [ "$CAPACITY" -lt "$CRITICAL_LEVEL" ]; then
            echo "CRITICAL_BAT" > "$STATUS_FILE"
        elif [ "$NET_OK" -eq 0 ] && [ "$WIFI_OK" -eq 1 ]; then
            echo "NO_INTERNET" > "$STATUS_FILE"
        elif [ "$PIHOLE_OK" -eq 1 ]; then
            # If current is low (less than 1A) - we're in idle mode (Full)
            if [ "$CURRENT_LIMIT" -lt 1000000 ]; then
                echo "PIHOLE_FULL" > "$STATUS_FILE"
            # If current is high - we're charging
            elif [ "$CAPACITY" -ge 90 ]; then
                echo "PIHOLE_FULL" > "$STATUS_FILE" # Just in case, if 100%
            else
                echo "PIHOLE_CHARGE" > "$STATUS_FILE"
            fi
        else
            echo "PIHOLE_FAIL" > "$STATUS_FILE"
        fi

        sleep 5
    done
}

# --- FUNCTION 2: EXECUTOR ---
blink_loop() {
    while true; do
        if [ -f "$STATUS_FILE" ]; then
            MODE=$(cat "$STATUS_FILE")
        else
            MODE="INIT"
        fi

        case "$MODE" in
            "CRITICAL_NO_WIFI")
                reset_leds; echo 255 > "$LED_R/brightness"; sleep 0.5; echo 0 > "$LED_R/brightness"; echo 255 > "$LED_B/brightness"; sleep 0.5 ;;
            "CRITICAL_BAT")
                reset_leds; echo 255 > "$LED_R/brightness"; sleep 0.5; echo 0 > "$LED_R/brightness"; sleep 0.5 ;;
            "NO_INTERNET")
                reset_leds; echo 255 > "$LED_B/brightness"; sleep 1 ;;
            "PIHOLE_FULL")
                reset_leds; echo 255 > "$LED_G/brightness"; sleep 2 ;;
            "PIHOLE_CHARGE")
                reset_leds; echo 255 > "$LED_G/brightness"; sleep 1; echo 0 > "$LED_G/brightness"; sleep 1 ;;
            "PIHOLE_FAIL")
                reset_leds; echo 255 > "$LED_R/brightness"; sleep 0.1; echo 0 > "$LED_R/brightness"; echo 255 > "$LED_B/brightness"; sleep 0.1 ;;
            *)
                sleep 0.5 ;;
        esac
    done
}

# --- LAUNCH ---
monitor_loop &
MONITOR_PID=$!
trap 'kill $MONITOR_PID; reset_leds; exit' INT TERM
blink_loop