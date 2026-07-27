#!/usr/bin/env bash

echo "========================================================"
echo "      ADB Wi-Fi Pairing & Connection Helper"
echo "========================================================"
echo ""

# Resolve ADB binary (prefer modern Android SDK platform-tools)
if [ -x "/opt/android-sdk/platform-tools/adb" ]; then
    ADB="/opt/android-sdk/platform-tools/adb"
elif command -v adb &> /dev/null; then
    ADB="adb"
else
    echo "[!] Error: adb command not found in PATH."
    exit 1
fi

echo "Make sure your Android device and host machine are connected to the SAME Wi-Fi network."
echo "On your phone, enable 'Wireless debugging' under Developer Options."
echo ""

read -p "Do you need to PAIR a new device? (y/N): " NEED_PAIR

if [[ "$NEED_PAIR" =~ ^[Yy]$ ]]; then
    read -p "Enter Pairing IP and Port (e.g. 192.168.1.50:37123): " PAIR_ADDR
    read -p "Enter 6-digit Wi-Fi Pairing Code: " PAIR_CODE
    
    echo "Pairing with $PAIR_ADDR..."
    "$ADB" pair "$PAIR_ADDR" "$PAIR_CODE"
    
    if [ $? -ne 0 ]; then
        echo "[!] Pairing failed. Please verify the IP, port, and code on your device."
        exit 1
    fi
    echo "[+] Pairing successful!"
    echo ""
fi

read -p "Enter Wireless Debugging IP and Port (e.g. 192.168.1.50:41235): " CONNECT_ADDR

echo "Connecting to $CONNECT_ADDR..."
"$ADB" connect "$CONNECT_ADDR"

echo ""
echo "Current ADB devices attached:"
"$ADB" devices
echo "========================================================"
