#!/bin/bash

# Jetson Nano Serial Connection Script
# Usage: ./jetson-serial-connect.sh [connect|disconnect|status]

DEVICE="/dev/tty.usbmodem14233243366313"
BAUDRATE="115200"
SESSION_NAME="jetson"

function show_usage() {
    echo "Usage: $0 [connect|disconnect|status|kill-all]"
    echo "  connect    - Connect to Jetson Nano serial console"
    echo "  disconnect - Disconnect current session"
    echo "  status     - Show connection status"
    echo "  kill-all   - Kill all screen sessions on this device"
}

function connect_jetson() {
    echo "Checking for existing connections..."
    
    # Check for existing processes using the device
    if lsof "$DEVICE" 2>/dev/null | grep -q .; then
        echo "Device is busy. Showing processes using $DEVICE:"
        lsof "$DEVICE"
        echo ""
        echo "Run: $0 kill-all  to terminate existing connections"
        return 1
    fi
    
    echo "Connecting to Jetson Nano at $DEVICE (${BAUDRATE} baud)..."
    echo "Use Ctrl+A then K then Y to exit screen session"
    echo "Use Ctrl+A then D to detach (keep session running)"
    echo ""
    
    screen -S "$SESSION_NAME" "$DEVICE" "$BAUDRATE"
}

function disconnect_jetson() {
    echo "Disconnecting from Jetson Nano..."
    screen -S "$SESSION_NAME" -X quit 2>/dev/null
    if [ $? -eq 0 ]; then
        echo "Session terminated successfully"
    else
        echo "No active session found"
    fi
}

function show_status() {
    echo "=== Jetson Nano Connection Status ==="
    echo "Device: $DEVICE"
    echo "Baud Rate: $BAUDRATE"
    echo ""
    
    if lsof "$DEVICE" 2>/dev/null | grep -q .; then
        echo "Status: CONNECTED"
        echo "Active processes:"
        lsof "$DEVICE"
    else
        echo "Status: DISCONNECTED"
    fi
    
    echo ""
    echo "Active screen sessions:"
    screen -list | grep -E "(jetson|$DEVICE)" || echo "None found"
}

function kill_all_connections() {
    echo "Killing all connections to $DEVICE..."
    
    # Kill any processes using the device
    PIDS=$(lsof -t "$DEVICE" 2>/dev/null)
    if [ -n "$PIDS" ]; then
        echo "Killing processes: $PIDS"
        sudo kill -9 $PIDS
    fi
    
    # Kill any screen sessions
    screen -S "$SESSION_NAME" -X quit 2>/dev/null
    
    echo "All connections terminated"
}

# Main script logic
case "${1:-connect}" in
    "connect"|"c")
        connect_jetson
        ;;
    "disconnect"|"d")
        disconnect_jetson
        ;;
    "status"|"s")
        show_status
        ;;
    "kill-all"|"k")
        kill_all_connections
        ;;
    "help"|"-h"|"--help")
        show_usage
        ;;
    *)
        echo "Unknown command: $1"
        show_usage
        exit 1
        ;;
esac
