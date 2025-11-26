#!/bin/bash
# Wi-Fi AP launcher with interactive menu, reset option, and optional internet sharing

# ANSI color codes for professional styling
RED='\033[0;31m'
GREEN='\033[0;32m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

CONFIG="/etc/default/wifi-ap"
[ -f "$CONFIG" ] && source "$CONFIG"

# Default configuration values if not set in $CONFIG
: "${AP_IFACE:=wlan0}"
: "${INTERNET_IFACE:=wlan0}"
: "${SSID:=MyAP}"
: "${PASSPHRASE:=defaultpassword}"

# Function to display a beautiful menu with colored text
show_menu() {
    clear
    echo -e "${BLUE}===========================================${NC}"
    echo -e "${BLUE}     🌐 Wi-Fi Learning Hub Setup Menu 🌐${NC}"
    echo -e "${BLUE}===========================================${NC}"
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
    echo -e "${BLUE}===========================================${NC}"
    echo -n -e "${GREEN}Enter your choice [1-6]: ${NC}"
}

# Function to reset configurations
reset_defaults() {
    echo -e "${GREEN}[+] Resetting to default settings...${NC}"
    # Stop any running create_ap processes
    if pgrep create_ap >/dev/null; then
        sudo killall create_ap
        echo -e "${GREEN}[+] Stopped running Wi-Fi access points.${NC}"
    fi
    # Disable IP forwarding
    echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
    echo -e "${GREEN}[+] Disabled IP forwarding.${NC}"
    # Clear iptables rules
    sudo iptables -t nat -F
    sudo iptables -F FORWARD
    sudo iptables -F
    echo -e "${GREEN}[+] Cleared iptables rules.${NC}"
    echo -e "${GREEN}[+] Configuration reset to defaults.${NC}"
}

# Validate interface
if ! ip link show "$AP_IFACE" >/dev/null 2>&1; then
    echo -e "${RED}Error: AP interface $AP_IFACE does not exist${NC}"
    exit 1
fi

# Main menu loop
while true; do
    show_menu
    read choice
    case $choice in
        1)
            echo -e "${GREEN}[+] Launching AP with internet sharing (WPA2 protected)...${NC}"
            echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
            sudo iptables -t nat -A POSTROUTING -o "$INTERNET_IFACE" -j MASQUERADE
            sudo iptables -A FORWARD -i ap0 -j ACCEPT
            sudo iptables -A FORWARD -o ap0 -m state --state RELATED,ESTABLISHED -j ACCEPT
            sudo create_ap "$AP_IFACE" "$INTERNET_IFACE" "$SSID" "$PASSPHRASE"
            exit 0
            ;;
        2)
            echo -e "${GREEN}[+] Launching AP with internet sharing (Open network)...${NC}"
            echo 1 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
            sudo iptables -t nat -A POSTROUTING -o "$INTERNET_IFACE" -j MASQUERADE
            sudo iptables -A FORWARD -i ap0 -j ACCEPT
            sudo iptables -A FORWARD -o ap0 -m state --state RELATED,ESTABLISHED -j ACCEPT
            sudo create_ap "$AP_IFACE" "$INTERNET_IFACE" "$SSID"
            exit 0
            ;;
        3)
            echo -e "${GREEN}[+] Launching AP without internet sharing (WPA2 protected)...${NC}"
            echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
            sudo iptables -t nat -F
            sudo iptables -F FORWARD
            sudo create_ap -n "$AP_IFACE" "$SSID" "$PASSPHRASE"
            exit 0
            ;;
        4)
            echo -e "${GREEN}[+] Launching AP without internet sharing (Open network)...${NC}"
            echo 0 | sudo tee /proc/sys/net/ipv4/ip_forward >/dev/null
            sudo iptables -t nat -F
            sudo iptables -F FORWARD
            sudo create_ap -n "$AP_IFACE" "$SSID"
            exit 0
            ;;
        5)
            reset_defaults
            echo -e "${GREEN}[+] Reset complete. Returning to menu...${NC}"
            sleep 2
            ;;
        6)
            echo -e "${GREEN}[+] Exiting...${NC}"
            exit 0
            ;;
        *)
            echo -e "${RED}Error: Invalid choice. Please select 1-6.${NC}"
            sleep 2
            ;;
    esac
done
