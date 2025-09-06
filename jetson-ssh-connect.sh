#!/bin/bash

# Jetson Nano SSH Connection Script
# Usage: ./jetson-ssh-connect.sh [connect|status|test|config]

JETSON_IP="192.168.1.140"
JETSON_USER="nvidia"
SSH_OPTIONS="-o ConnectTimeout=10 -o UserKnownHostsFile=~/.ssh/known_hosts"

function show_usage() {
    echo "Usage: $0 [connect|status|test|config|scp-to|scp-from]"
    echo "  connect   - SSH into Jetson Nano (default)"
    echo "  status    - Check SSH connection status"
    echo "  test      - Test SSH connectivity without connecting"
    echo "  config    - Show current configuration"
    echo "  scp-to    - Copy file TO Jetson: $0 scp-to <local_file> [remote_path]"
    echo "  scp-from  - Copy file FROM Jetson: $0 scp-from <remote_file> [local_path]"
    echo ""
    echo "Examples:"
    echo "  $0                                    # Connect via SSH"
    echo "  $0 scp-to ~/file.txt ~/jetson/       # Copy file to Jetson"
    echo "  $0 scp-from ~/jetson/log.txt ~/      # Copy file from Jetson"
}

function test_connection() {
    echo "Testing SSH connection to $JETSON_USER@$JETSON_IP..."
    
    if ping -c 3 -W 3000 "$JETSON_IP" >/dev/null 2>&1; then
        echo "✅ Ping successful - Jetson Nano is reachable"
    else
        echo "❌ Ping failed - Check if Jetson Nano is powered on and connected to WiFi"
        return 1
    fi
    
    if ssh $SSH_OPTIONS "$JETSON_USER@$JETSON_IP" "echo 'SSH test successful'" 2>/dev/null; then
        echo "✅ SSH connection successful"
        return 0
    else
        echo "❌ SSH connection failed - Check if SSH service is running on Jetson"
        echo "   Try running on Jetson: sudo systemctl start ssh"
        return 1
    fi
}

function connect_ssh() {
    echo "Connecting to Jetson Nano via SSH..."
    echo "IP: $JETSON_IP"
    echo "User: $JETSON_USER"
    echo ""
    echo "Tips:"
    echo "  - Use 'exit' to disconnect"
    echo "  - Ctrl+C to interrupt running commands"
    echo "  - Use 'screen -r' to reconnect to serial session if needed"
    echo ""
    
    # Test first
    if ! test_connection >/dev/null 2>&1; then
        echo "Connection test failed. Running full test..."
        test_connection
        echo ""
        echo "You can still try to connect manually. Proceeding..."
        echo ""
    fi
    
    ssh $SSH_OPTIONS "$JETSON_USER@$JETSON_IP"
}

function show_status() {
    echo "=== Jetson Nano SSH Status ==="
    echo "Target: $JETSON_USER@$JETSON_IP"
    echo ""
    
    # Check network connectivity
    if ping -c 1 -W 1000 "$JETSON_IP" >/dev/null 2>&1; then
        echo "Network: ✅ REACHABLE"
        
        # Get more network info
        PING_TIME=$(ping -c 1 "$JETSON_IP" | grep "time=" | awk -F'time=' '{print $2}' | awk '{print $1}')
        if [ -n "$PING_TIME" ]; then
            echo "Ping time: $PING_TIME"
        fi
    else
        echo "Network: ❌ UNREACHABLE"
    fi
    
    # Check SSH
    if ssh $SSH_OPTIONS "$JETSON_USER@$JETSON_IP" "uptime" 2>/dev/null; then
        echo "SSH: ✅ CONNECTED"
        echo ""
        echo "Jetson system info:"
        ssh $SSH_OPTIONS "$JETSON_USER@$JETSON_IP" "echo 'Hostname:' \$(hostname); echo 'Uptime:' \$(uptime -p); echo 'Load:' \$(cat /proc/loadavg); echo 'Memory:' \$(free -h | grep Mem)"
    else
        echo "SSH: ❌ FAILED"
    fi
    
    echo ""
    echo "Active SSH connections to Jetson:"
    ps aux | grep "ssh.*$JETSON_IP" | grep -v grep || echo "None found"
}

function show_config() {
    echo "=== Jetson Nano SSH Configuration ==="
    echo "IP Address: $JETSON_IP"
    echo "Username: $JETSON_USER"
    echo "SSH Options: $SSH_OPTIONS"
    echo ""
    echo "To change configuration, edit this script:"
    echo "  $0"
    echo ""
    echo "Jetson Nano should be accessible at:"
    echo "  ssh $JETSON_USER@$JETSON_IP"
}

function scp_to_jetson() {
    local local_file="$1"
    local remote_path="${2:-~/}"
    
    if [ -z "$local_file" ]; then
        echo "Usage: $0 scp-to <local_file> [remote_path]"
        echo "Example: $0 scp-to ~/myfile.txt ~/jetson/"
        return 1
    fi
    
    if [ ! -f "$local_file" ]; then
        echo "Error: Local file '$local_file' not found"
        return 1
    fi
    
    echo "Copying '$local_file' to $JETSON_USER@$JETSON_IP:$remote_path"
    scp $SSH_OPTIONS "$local_file" "$JETSON_USER@$JETSON_IP:$remote_path"
}

function scp_from_jetson() {
    local remote_file="$1"
    local local_path="${2:-.}"
    
    if [ -z "$remote_file" ]; then
        echo "Usage: $0 scp-from <remote_file> [local_path]"
        echo "Example: $0 scp-from ~/jetson/log.txt ~/Downloads/"
        return 1
    fi
    
    echo "Copying $JETSON_USER@$JETSON_IP:$remote_file to '$local_path'"
    scp $SSH_OPTIONS "$JETSON_USER@$JETSON_IP:$remote_file" "$local_path"
}

# Main script logic
case "${1:-connect}" in
    "connect"|"c"|"ssh")
        connect_ssh
        ;;
    "status"|"s")
        show_status
        ;;
    "test"|"t")
        test_connection
        ;;
    "config"|"cfg")
        show_config
        ;;
    "scp-to"|"upload")
        scp_to_jetson "$2" "$3"
        ;;
    "scp-from"|"download")
        scp_from_jetson "$2" "$3"
        ;;
    "help"|"-h"|"--help")
        show_usage
        ;;
    *)
        echo "Unknown command: $1"
        echo ""
        show_usage
        exit 1
        ;;
esac
