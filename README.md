# 🖥️ Complete Guide: VirtualBox with Secure Boot on Ubuntu

## 🚨 Initial Problem

When trying to use VirtualBox with Secure Boot enabled, the following error appears:

```
Kernel driver not installed (rc=-1908)
The VirtualBox Linux kernel driver is either not loaded or not set up correctly.
```

This occurs because Secure Boot requires all kernel modules to be signed with a trusted key, and Ubuntu doesn't automatically sign VirtualBox modules.

## 📋 Prerequisites

- ✅ Ubuntu with Secure Boot enabled
- ✅ VirtualBox installed
- ✅ Root/sudo access
- ✅ Internet connection

## 🔧 Complete Solution

### 🔍 Step 1: Verify the current kernel

```
uname -r
```

Write down the kernel version, you'll need it later.

### 🔍 Step 2: Check module status

```
lsmod | grep vbox
```

If it shows nothing, the modules are not loaded (expected behavior).

### 📦 Step 3: Install necessary dependencies

```
sudo apt install --reinstall linux-headers-$(uname -r) virtualbox-dkms dkms build-essential
```

Wait for the installation to complete.

### ⚠️ Step 4: Confirm the Secure Boot problem

```
sudo modprobe vboxdrv
```

**Expected result:**
```
modprobe: ERROR: could not insert 'vboxdrv': Key was rejected by service
```

This error confirms that Secure Boot is blocking unsigned modules.

### 🗑️ Step 5: Remove current VirtualBox modules

```
sudo dkms remove virtualbox/7.0.16 --all
```

**Note:** Adjust the version (7.0.16) according to your installation. You can verify it with `dpkg -l | grep virtualbox`.

### 🔐 Step 6: Install the module signing script

The `sign-vbox.sh` script and installation helper are available in the `scripts/` directory of this repository.

**Option A: 🤖 Automated Installation (Recommended)**

```
cd scripts/
sudo ./install-signing-script.sh
```

This will automatically:
1. 📁 Create the `/root/module-signing` directory
2. ⚙️ Install and configure the signing script
3. 🔧 Configure DKMS to use it

**Option B: 🔧 Manual Installation**

```
sudo mkdir -p /root/module-signing
sudo cp scripts/sign-vbox.sh /root/module-signing/
sudo chmod +x /root/module-signing/sign-vbox.sh
echo 'SIGN_TOOL="/root/module-signing/sign-vbox.sh"' | sudo tee /etc/dkms/virtualbox.conf
```

The `sign-vbox.sh` script automatically handles:
- 📦 Decompression of zstd-compressed modules
- ✍️ Signing with SHA256 and MOK keys
- 🔄 Recompression for compatibility

### 🔨 Step 7: Recompile VirtualBox modules

```
sudo dkms install virtualbox/7.0.16
```

**Expected output:**
```
Sign command: /usr/bin/kmodsign
Signing key: /var/lib/shim-signed/mok/MOK.priv
Public certificate (MOK): /var/lib/shim-signed/mok/MOK.der
Building module:
[...]
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxdrv/vboxdrv.ko
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxnetadp/vboxnetadp.ko
Signing module /var/lib/dkms/virtualbox/7.0.16/build/vboxnetflt/vboxnetflt.ko
[...]
```

**Important note:** Ubuntu automatically uses MOK keys stored in `/var/lib/shim-signed/mok/`. These keys are automatically generated during Ubuntu installation.

### 🔍 Step 8: Check if Ubuntu's MOK key is enrolled

```
sudo mokutil --test-key /var/lib/shim-signed/mok/MOK.der
```

If the result is **"is not enrolled"**, continue with the next step.

### 🔑 Step 9: Import the MOK key into UEFI firmware

```
sudo mokutil --import /var/lib/shim-signed/mok/MOK.der
```

It will ask you to enter a password **twice**. This is a temporary password that you'll only use once on the next reboot. Choose something simple and easy to remember (for example: "1234" or "password").

**Expected output:**
```
input password:
input password again:
```

### 🔄 Step 10: Restart the system to enroll the key

```
sudo reboot
```

### 🔵 Step 11: Enroll the key in MOK Manager (Blue screen)

During reboot, **before Ubuntu loads**, a **blue screen** called "**Perform MOK Management**" or "**MOK Manager**" will appear.

**Follow these steps carefully:**

1. Use the arrow keys to select **"Enroll MOK"**
2. Press Enter
3. Select **"Continue"**
4. Press Enter
5. When asked **"Enroll the key(s)?"**, select **"Yes"**
6. Press Enter
7. It will ask for the password you created in Step 11. **Enter it** (you won't see what you're typing)
8. Press Enter
9. Select **"Reboot"**
10. Press Enter

The system will reboot and Ubuntu will load normally.

### ✅ Step 12: Verify that modules load correctly

```
sudo modprobe vboxdrv
```

**If it shows no error**, it means it worked correctly. The absence of output is a good sign.

### 📊 Step 13: Confirm that modules are loaded

```
lsmod | grep vbox
```

**Expected result:**
```
vboxnetadp             28672  0
vboxnetflt             32768  0
vboxdrv               696320  2 vboxnetadp,vboxnetflt
```

You should see the three VirtualBox modules loaded.

### 🚀 Step 14: Start VirtualBox

```
virtualbox
```

Or open VirtualBox from the applications menu.

---

## ⚠️ Additional Problem: KVM Conflict

### 🚨 Symptom

When trying to start a virtual machine, the following error appears:

```
VirtualBox can't enable the AMD-V extension. Please disable the KVM kernel extension, 
recompile your kernel and reboot (VERR_SVM_IN_USE).
Result Code: NS_ERROR_FAILURE (0X80004005)
Component: ConsoleWrap
Interface: IConsole {6ac83d89-6ee7-4e33-8ae6-b257b2e81be8}
```

### 🔍 Cause

The KVM (Kernel-based Virtual Machine) modules are loaded and are using hardware virtualization (AMD-V or Intel VT-x), blocking VirtualBox.

### 🩹 Temporary Solution: Unload KVM modules

For **AMD** (Ryzen, Athlon processors, etc.):
```
sudo rmmod kvm_amd
sudo rmmod kvm
```

For **Intel** (Core i3/i5/i7/i9 processors, etc.):
```
sudo rmmod kvm_intel
sudo rmmod kvm
```

After running these commands, try starting your VM in VirtualBox again.

### 🛡️ Permanent Solution: Prevent KVM from loading automatically

If you don't use KVM/QEMU and only use VirtualBox, you can prevent KVM modules from loading at startup:

```
echo 'blacklist kvm' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf
echo 'blacklist kvm_amd' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf  # For AMD
echo 'blacklist kvm_intel' | sudo tee -a /etc/modprobe.d/blacklist-kvm.conf  # For Intel
```

Then update initramfs and reboot:

```
sudo update-initramfs -u
sudo reboot
```

**⚠️ Note:** If you use both VirtualBox and KVM-based tools (like virt-manager, QEMU, etc.), **DO NOT apply the permanent solution**. Instead, use the temporary solution by unloading KVM modules only when you need to use VirtualBox.

---

## 🎯 Final Verification

✅ **If everything worked correctly:**

- 📊 `lsmod | grep vbox` shows three modules: vboxdrv, vboxnetflt, vboxnetadp
- 🚀 VirtualBox starts without kernel driver errors
- 💻 You can create and start virtual machines without issues
- 🔒 Secure Boot remains enabled (verify with `mokutil --sb-state`)

---

## 📝 Important Notes

### 🔄 Persistence between updates

- **This configuration persists between kernel updates**
- Every time the kernel is updated, DKMS automatically:
  1. 🔨 Recompiles VirtualBox modules
  2. ✍️ Signs them with the enrolled MOK key
  3. 📦 Installs them in the new kernel
- **You don't need to repeat the MOK enrollment process**

### 📍 Key locations

- **🔑 Ubuntu MOK keys:** `/var/lib/shim-signed/mok/`
  - `MOK.priv` - Private key (used for signing)
  - `MOK.der` - Public key (enrolled in UEFI firmware)
- **⚙️ Custom signing script:** `/root/module-signing/sign-vbox.sh`
- **🔧 DKMS configuration:** `/etc/dkms/virtualbox.conf`

### 🛡️ Security

- The private key (`MOK.priv`) is protected with 600 permissions (only root can read it)
- This key can only sign kernel modules, not user executables
- Secure Boot continues to protect the boot process

### 🔧 Troubleshooting

If VirtualBox stops working after a kernel update:

1. 🔍 Verify that modules are compiled:
   ```
   ls /lib/modules/$(uname -r)/updates/dkms/vbox*
   ```

2. 🔨 If they don't exist, recompile:
   ```
   sudo dkms install virtualbox/$(dpkg -l | grep virtualbox-dkms | awk '{print $3}' | cut -d'-' -f1)
   ```

3. 🔑 Verify that the MOK key is still enrolled:
   ```
   sudo mokutil --test-key /var/lib/shim-signed/mok/MOK.der
   ```

4. ⚡ Try loading the modules:
   ```
   sudo modprobe vboxdrv
   lsmod | grep vbox
   ```

---

## 📚 References

- [Ubuntu Secure Boot Documentation](https://wiki.ubuntu.com/UEFI/SecureBoot)
- [VirtualBox Manual - Secure Boot](https://www.virtualbox.org/manual/)
- [DKMS Documentation](https://github.com/dell/dkms)
- [MOK Utility Manual](https://manpages.ubuntu.com/manpages/jammy/man1/mokutil.1.html)

---

## 🙏 Credits

This guide was created based on practical experience solving the VirtualBox with Secure Boot problem on Ubuntu, compiling information from various Linux community sources.

**📅 Last updated:** November 2025  
**🧪 Tested on:** Ubuntu 24.04 LTS with kernel 6.14.0-35-generic  
**📦 VirtualBox version:** 7.0.16

---

## 🛡️ Authors and acknowledgment

PX1 - devidence.dev ©

## 📄 License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.
