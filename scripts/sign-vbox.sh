#!/bin/bash

# VirtualBox Module Signing Script for Secure Boot
# This script automatically signs VirtualBox kernel modules for use with Secure Boot
# 
# Usage: ./sign-vbox.sh module [module...]
# 
# This script handles:
# - Decompression of zstd-compressed modules
# - Signing with SHA256 and MOK keys
# - Recompression for compatibility

if [[ -z "$1" ]]; then
    echo "Usage: $0 module [module...]"
    exit 1
fi

mydir=/root/module-signing
KERNELVER=${KERNELVER:-$(uname -r)}

do_sign() {
    /lib/modules/$KERNELVER/build/scripts/sign-file sha256 $mydir/MOK.priv $mydir/MOK.der "$1"
}

for module in $@; do
    echo "Signing module: $module"
    module_basename=${module:0:-3}
    module_suffix=${module: -3}
    module_basename2=${module:0:-4}
    module_suffix2=${module: -4}

    if [[ "$module_suffix2" == ".zst" ]]; then
        zstd -q -f -d $module
        do_sign $module_basename2
        zstd -q -19 -f -o $module $module_basename2
        rm -f $module_basename2
    else
        do_sign $module
    fi
done
