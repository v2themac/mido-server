![OS](https://img.shields.io/badge/OS-PostmarketOS-blue) 
![Architecture](https://img.shields.io/badge/Architecture-ARM64-red)

# 📱 Mido Home Server (Xiaomi Redmi Note 4X)

A sustainable, low-power Linux server project utilizing a legacy **Xiaomi Redmi Note 4X (mido)**.

This project demonstrates how e-waste can be repurposed into a reliable, self-healing Edge Infrastructure running critical network services.

> **Key Achievement:** Converted an Android phone into a headless server with **~1.5 min boot time** (3x optimization), **99.9% uptime** via automated watchdogs, and **graceful data handling** on eMMC storage.

---

## 🏗 Architecture & Stack

The system is built on **PostmarketOS** (Alpine Linux Edge) using the Mainline Linux Kernel (6.x), avoiding legacy Android kernels.

|**Component**|**Technology**|**Role**|
|---|---|---|
|**OS**|PostmarketOS|Lightweight, RAM-efficient base system (OpenRC).|
|**DNS / AdBlock**|Pi-hole + Unbound|Network-wide ad-blocking and recursive DNS resolution (Dockerized).|
|**Networking**|Tailscale|Mesh VPN for secure remote access without public IP (Exit Node enabled).|
|**Orchestration**|Docker Compose|Container management optimized for `aarch64`.|
|**Automation**|Bash + OpenRC|Custom daemons for self-healing and hardware control.|

---

## 📂 Project Structure

Plaintext

```
mido-home-server/
├── configs/             # System configurations (Logrotate, Aliases)
├── docker/              # Docker Compose files (Pi-hole, Unbound)
├── docs/                # Documentation
│   └── install_PMOS.md  # Step-by-step installation guide
├── scripts/             # Custom automation scripts
│   ├── led-monitor.sh   # Visual status indicator
│   ├── safe-reboot.sh   # Graceful shutdown handler
│   ├── screen_off.sh    # Display power management
│   └── wifi_watchdog.sh # Self-healing network monitor
└── services/            # OpenRC init scripts (Service definitions)
```

---

## 🤖 Automation & Self-Healing

To ensure enterprise-grade reliability on consumer hardware, several custom daemons were engineered.

### 1. Network Auto-Recovery (`wifi_watchdog.sh`)

Since the device relies on Wi-Fi, connection stability is critical.

- **Logic:** Implements an **Adaptive Polling** mechanism.
    
    - _Normal state:_ Checks connectivity every 3 minutes.
    - _Panic state:_ Checks every 1 minute upon failure.
    
- **Escalation Strategy:**
    
    1. **Soft Fix:** Restarts the Wi-Fi radio module (`nmcli radio`) after 2 failures.
    2. **Hard Fix:** Initiates a **Safe Reboot** after 5 consecutive failures to recover driver state.
    
- **Intelligence:** Distinguishes between ISP outages (Gateway reachable) and Interface failures.

### 2. Data Integrity & Safe Reboot (`safe-reboot`)

Standard `reboot` commands can corrupt Docker databases (e.g., Pi-hole FTL) on slow eMMC storage.

- **Solution:** A wrapper script that ensures:
    
    1. `fsync` buffers to disk.
    2. Gracefully stops Tailscale (prevents leakages).
    3. Sends `SIGTERM` to Docker containers (saving DBs properly).
    4. Reboots only after all I/O operations are finished.

### 3. Hardware Optimization

- **Boot Speed Optimization:** Reduced boot time from **~5 min to ~1.5 min** by disabling `udev-settle` and enabling asynchronous hardware initialization.
- **Screen Management:** `screen_off` daemon disables the display backlight 30s after boot to reduce heat and power consumption.
- **LED Monitor:** Uses the notification LED to indicate server health status without a connected display.

---

## 🛠 Maintenance

### Log Rotation

Storage on embedded devices is limited. `Logrotate` policies are configured with `copytruncate` strategy to keep logs (Tailscale, Watchdogs) under **5MB**, preventing disk exhaustion.

### Installation

For detailed instructions on flashing PostmarketOS and initial setup, see:

👉 **[Installation Guide](https://github.com/v2themac/mido-server/blob/main/install_PMOS.md)**

For detailed instructions on installing software and configuretions, see:

👉 **[Installation Guide](https://github.com/v2themac/mido-server/blob/main/CONFIG.md)**

---

## 📊 Performance Benchmarks

- **Boot Time:** ~90 seconds (Cold boot to SSH ready).
- **Idle RAM Usage:** ~450MB / 3GB.
- **Power Consumption:** Extremely low (Snapdragon 625 efficiency).

---

### 📝 License

MIT License.

---
