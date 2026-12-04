#!/usr/bin/env bash

# SPDX-License-Identifier: BSD-3-Clause
# Copyright 2026 <Nitrux Latinoamericana S.C. <hello@nxos.org>>


# -- Exit on errors.

set -euo pipefail


# -- Prepare source.

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
export KERNEL_VERSION="${KERNEL_VERSION:-$(tr -d '[:space:]' < VERSION)}"
upstream_version="$(tr -d '[:space:]' < UPSTREAM_VERSION)"
PACKAGE_VERSION="${PACKAGE_VERSION:-$(dpkg-parsechangelog -l debian/changelog --show-field Version)}"


# -- Check the package version.

if [ "${PACKAGE_VERSION%-*}" != "$upstream_version" ]; then
    echo "PACKAGE_VERSION must use upstream version $upstream_version." >&2
    exit 1
fi


# -- Check the target kernel headers and configuration.

if [ ! -d "/lib/modules/$KERNEL_VERSION/build" ]; then
    echo "Missing kernel headers: linux-headers-$KERNEL_VERSION" >&2
    exit 1
fi
kernel_config="/boot/config-$KERNEL_VERSION"
if [ ! -r "$kernel_config" ]; then
    kernel_config="/lib/modules/$KERNEL_VERSION/build/.config"
fi
if ! grep -qx 'CONFIG_SCHED_CLASS_EXT=y' "$kernel_config" || \
   ! grep -qx 'CONFIG_DEBUG_INFO_BTF=y' "$kernel_config"; then
    echo "The target kernel requires CONFIG_SCHED_CLASS_EXT=y and CONFIG_DEBUG_INFO_BTF=y." >&2
    exit 1
fi


# -- Configure the Rust toolchain.

export CARGO_HOME="$repo_root/.cargo"
export RUSTUP_HOME="$repo_root/.rustup"
export PATH="$CARGO_HOME/bin:$PATH"
export RUSTUP_TOOLCHAIN=stable
command -v cargo >/dev/null


# -- Prepare the upstream source.

mkdir -p build
work_dir="$(mktemp -d "$repo_root/build/work.XXXXXXXX")"
source_dir="$work_dir/scx"
git clone --depth 1 --branch "v$upstream_version" \
    https://github.com/sched-ext/scx.git "$source_dir"
cp -a debian "$source_dir/"
cd "$source_dir"


# -- Set the package version.

if [ "$(dpkg-parsechangelog --show-field Version)" != "$PACKAGE_VERSION" ]; then
    DEBFULLNAME='Nitrux Latinoamericana S.C.' DEBEMAIL=hello@nxos.org \
        dch --newversion "$PACKAGE_VERSION" --distribution unstable \
        "Build for Nitrux kernel $KERNEL_VERSION."
fi


# -- Build Debian packages.

dpkg-buildpackage --no-sign --build=binary


# -- Copy packages to ./build/ for CI consistency.

find "$work_dir" -maxdepth 1 -type f -name '*.deb' -exec cp -f {} "$repo_root/build/" \;
echo "Packages are in $repo_root/build"
