#!/bin/bash

# let it sleep for a while after fresh boot for the sake of reliability
sleep 30
echo 1 | sudo tee /sys/class/backlight/backlight/brightness && echo 0 | sudo tee /sys/class/backlight/backlight/brightness
