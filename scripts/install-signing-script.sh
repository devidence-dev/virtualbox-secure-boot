#!/bin/bash

# Installation script for VirtualBox module signing setup
# This script automates Steps 6-8 from the guide
# 
# Usage: sudo ./install-signing-script.sh
# 
# Requirements:
# - Root or sudo privileges
# - Ubuntu with Secure Boot enabled

set -e

if [[ $EUID -ne 0 ]]; then
    echo "This script must be run as root"
    exit 1
fi

echo "=== VirtualBox Module Signing Setup ==="
echo

# Get the directory where this script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"

# Step 1: Create the module-signing directory
echo "[1/3] Creating module-signing directory..."
mkdir -p /root/module-signing

# Step 2: Copy the signing script
echo "[2/3] Installing signing script..."
cp "$SCRIPT_DIR/sign-vbox.sh" /root/module-signing/sign-vbox.sh
chmod +x /root/module-signing/sign-vbox.sh

# Step 3: Configure DKMS
echo "[3/3] Configuring DKMS..."
echo 'SIGN_TOOL="/root/module-signing/sign-vbox.sh"' | tee /etc/dkms/virtualbox.conf > /dev/null

echo
echo "=== Installation Complete ==="
echo
echo "Next steps:"
echo "1. Recompile VirtualBox modules:"
echo "   sudo dkms install virtualbox/\$(dpkg -l | grep virtualbox-dkms | awk '{print \$3}' | cut -d'-' -f1)"
echo
echo "2. Import the MOK key (if not already enrolled):"
echo "   sudo mokutil --import /var/lib/shim-signed/mok/MOK.der"
echo
echo "3. Reboot and enroll the key in MOK Manager (blue screen)"
echo
