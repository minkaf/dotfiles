#!/bin/sh
# Called by DKMS from its build directory (see dkms.conf).
# Builds with the same compiler as the kernel: gcc on Ubuntu, clang on
# CachyOS (its kernels are built with clang, which needs LLVM=1).
#   dkms-make.sh <kernel build dir> [modules|clean]
set -e
KDIR="$1"
TARGET="${2:-modules}"
if grep -q '^CONFIG_CC_IS_CLANG=y' "$KDIR/.config" 2>/dev/null; then
    exec make -C "$KDIR" M="$(pwd)/src" LLVM=1 "$TARGET"
fi
exec make -C "$KDIR" M="$(pwd)/src" "$TARGET"
