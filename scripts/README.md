# Scripts Directory

This directory contains helper scripts for setting up VirtualBox with Secure Boot on Ubuntu.

## Contents

### `sign-vbox.sh`
The main VirtualBox module signing script. This script:
- Handles module signing with SHA256 and MOK keys
- Automatically decompresses zstd-compressed modules
- Signs the modules
- Recompresses them for compatibility

**Location in guide:** Step 7

### `install-signing-script.sh`
Automated installation script that performs Steps 6-8 from the main guide:
1. Creates the `/root/module-signing` directory
2. Installs `sign-vbox.sh` with proper permissions
3. Configures DKMS to use the signing script

**Usage:**
```bash
sudo ./install-signing-script.sh
```

**Location in guide:** Steps 6-8

## Quick Setup

Instead of manually running each step, you can use the installation script:

```bash
# Clone or download the repository
cd virtualbox-secure-boot/scripts

# Run the installer (requires sudo)
sudo ./install-signing-script.sh

# Then follow the on-screen instructions
```

## Requirements

- Ubuntu with Secure Boot enabled
- `dkms` and `build-essential` packages installed
- Root/sudo access
- VirtualBox installed with DKMS support

## Manual Installation

If you prefer to install manually:

1. Copy `sign-vbox.sh` to `/root/module-signing/`:
   ```bash
   sudo mkdir -p /root/module-signing
   sudo cp sign-vbox.sh /root/module-signing/
   sudo chmod +x /root/module-signing/sign-vbox.sh
   ```

2. Configure DKMS:
   ```bash
   echo 'SIGN_TOOL="/root/module-signing/sign-vbox.sh"' | sudo tee /etc/dkms/virtualbox.conf
   ```

3. Recompile VirtualBox modules:
   ```bash
   sudo dkms install virtualbox/<version>
   ```

4. Follow the rest of the main guide from Step 10 onwards

## References

- See the main `README.md` for the complete guide
- See `README-ES.md` for the Spanish version
