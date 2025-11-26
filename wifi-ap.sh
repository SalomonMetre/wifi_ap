#!/bin/bash
# Wi-Fi AP launcher with interactive menu, reset option, and optional internet sharing

CONFIG="/etc/default/wifi-ap"
[ -f "$CONFIG" ] && source "$CONFIG"

# Default configuration values if not set in $CONFIG
: "${AP_IFACE:=wlan0}"
: "${INTERNET_IFACE:=wlan0}"
: "${SSID:=MyAP}"
: "${PASSPHRASE:=defaultpassword}"

# Function to display a beautiful menu without showing SSID or passphrase
show_menu() {
    clear
    echo "==========================================="
    echo "     🌐 Wi-Fi Learning Hub Setup Menu 🌐"
    echo "==========================================="
    echo "Choose a Wi-Fi mode for your Learning Hub:"
    echo ""
    echo "  1) Online with Password"
    echo "     - Shares internet, password-protected"
    echo "  2) Online with No Password"
    echo "     - Shares internet, open to all"
    echo "  3) Offline with Password"
    echo "     - No internet, password-protected"
    echo "  4) Offline with No Password"
    echo "     - No internet, open to all"
    echo "  5) Reset to Defaults"
    echo "     - Stops AP, clears settings, and reverts to defaults"
    echo "  6) Exit"
    echo ""
    echo "==========================================="
    echo -n "Enter your choice [1-6]: "
}

# Function to reset configurations
reset_defaults() {
    echo "[+] Resetting to default settings..."
    # Stop any running create_ap processes
    if pgrep create_ap >/dev/null; then
        sudo killall create_ap
        echo "[+] Stopped running Wi-Fi access points."
    fi
    # Disable IP forwarding
    echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward
    # Clear iptables rules
    sudo iptables -t nat -F
    sudo iptables -F FORWARD
    sudo iptables -F
    echo "[+] Cleared iptables rules and disabled IP forwarding."
    echo "[+] Configuration reset to defaults."
}

# Validate interface
if ! ip link show "$AP_IFACE" >/dev/null 2>&1; then
    echo "Error: AP interface $AP_IFACE does not exist"
    exit 1
fi

# Main menu loop
while true; do
    show_menu
    read choice
    case $choice in
        1)
            echo "[+] Launching AP with internet sharing (WPA2 protected)..."
            echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward
            sudo iptables -t nat -A POSTROUTING -o "$INTERNET_IFACE" -j MASQUERADE
            sudo iptables -A FORWARD -i ap0 -j ACCEPT
            sudo iptables -A FORWARD -o ap0 -m state --state RELATED,ESTABLISHED -j ACCEPT
            sudo create_ap "$AP_IFACE" "$INTERNET_IFACE" "$SSID" "$PASSPHRASE"
            exit 0
            ;;
        2)
            echo "[+] Launching AP with internet sharing (Open network)..."
            echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward
            sudo iptables -t nat -A POSTROUTING -o "$INTERNET_IFACE" -j MASQUERADE
            sudo iptables -A FORWARD -i ap0 -j ACCEPT
            sudo iptables -A FORWARD -o ap0 -m state --state RELATED,ESTABLISHED -j ACCEPT
            sudo create_ap "$AP_IFACE" "$INTERNET_IFACE" "$SSID"
            exit 0
            ;;
        3)
            echo "[+] Launching AP without internet sharing (WPA2 protected)..."
            echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward
            sudo iptables -t nat -F
            sudo iptables -F FORWARD
            sudo create_ap -n "$AP_IFACE" "$SSID" "$PASSPHRASE"
            exit 0
            ;;
        4)
            echo "[+] Launching AP without internet sharing (Open network)..."
            echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward
            sudo iptables -t nat -F
            sudo iptables -F FORWARD
            sudo create_ap -n "$AP_IFACE" "$SSID"
            exit 0
            ;;
        5)
            reset_defaults
            echo "[+] Reset complete. Returning to menu..."
            sleep 2
            ;;
        6)
            echo "[+] Exiting..."
            exit 0
            ;;
        *)
            echo "Error: Invalid choice. Please select 1-6."
            sleep 2
            ;;
    esac
done
