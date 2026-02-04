### In order to isntall Postmarket OS we need such prerequisites:

1. Mido with unlocked bootloader (guide link) - this step requires Windows computer, all other steps you can do with Linux or Mac.
2. TWRP flashed as a Recovery partition (makes life easier)
3. Compiled Postmarket OS image for our device (link)
4. Flash compiled image to Mido


### Steps 1 and 2: I used [this YT video](https://www.youtube.com/watch?v=LQFhR0d1b20) as a guide.
### Step 3: We need to build our own system image because Mido is old and unmaintained. Proceed here [Installation/Using pmbootstrap](https://wiki.postmarketos.org/wiki/Installation/Using_pmbootstrap).

After the `pmbootstrap init` command i used following prompts:

1. Work part: default (just press enter)
2. Channel: `edge`
3. Vendor: `xiaomi`
4. Device codename: `mido`
5. User interface: `console` (I had issue with displaying info, read below)
6. Username/Password: self-explainatory
7. Extra packages: I used `nano, htop, docker`. Feel free to add what you need

Once the configuration is done, run the installation command. This will download the kernel, packages, and generate the root filesystem.

```bash
pmbootstrap install
```

If you selected `console` UI, the screen might stay black after booting because the mainline kernel driver needs a specific argument to activate the display on `mido`. To fix this, you need to edit the kernel command line arguments before flashing (or edit the deviceinfo file and rebuild).

1. Open the device configuration file: `~/.local/var/pmbootstrap/cache_git/pmaports/device/testing/device-xiaomi-mido/deviceinfo`
2. Find the line starting with `deviceinfo_kernel_cmdline`.
3. Append `msm.prefer_mdp5=true` to the existing arguments inside the quotes.
4. Run `pmbootstrap install` again to apply changes to the boot image.


### Step 4: Flash the compiled image 

For this step, you need to put your phone into **Fastboot mode** (Turn off, then hold `Volume Down` + `Power` until you see the rabbit wearing ushanka hat).

**Important:** We need to flash `lk2nd` first. It serves as a secondary bootloader that allows the mainline kernel to boot correctly on this device.

```bash
# 1. Flash the lk2nd bootloader

pmbootstrap flasher flash_lk2nd

# Note: After flashing lk2nd, the phone might reboot.
# You need to enter Fastboot mode again. You will see the lk2nd screen.

# 2. Flash the kernel

pmbootstrap flasher flash_kernel

# 3. Flash the system (rootfs)
# We flash to the 'userdata' partition to utilize the full storage capacity

pmbootstrap flasher flash_rootfs --partition userdata
```

### Step 5: First Boot and SSH

1. Reboot the phone (`fastboot reboot` or hold the power button).
2. You should see the PostmarketOS logo followed by a text login prompt on the phone screen.
3. Connect the phone to your computer via USB. It will act as a USB Ethernet device.
4. Access the server via SSH:

```bash
# Connect using the user you created in Step 3
# The default IP for USB networking is usually 172.16.42.1
ssh user@172.16.42.1
```


### Step 6: WiFi setup

1. **Check available networks:**

```bash
# Scan for available Wi-Fi networks
nmcli device wifi list
```

If you don't see any networks, make sure your WiFi is ON: `nmcli radio wifi on`
2. **Connect:** Change `MyWifiName` and `MyPassword` accordingly

```Bash
# Connect to a specific SSID
sudo nmcli device wifi connect "MyWifiName" password "MyPassword"
```

In case of successful connection you'll see `Device 'wlan0' successfully activated`.