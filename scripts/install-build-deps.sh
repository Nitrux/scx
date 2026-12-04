#!/usr/bin/env bash

# SPDX-License-Identifier: BSD-3-Clause
# Copyright 2026 <Nitrux Latinoamericana S.C. <hello@nxos.org>>


# -- Exit on errors.

set -euo pipefail


# -- Read the target kernel version.

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
KERNEL_VERSION="${KERNEL_VERSION:-$(tr -d '[:space:]' < "$repo_root/VERSION")}"


# -- Check if running as root.

if [ "$EUID" -ne 0 ]; then APT_COMMAND=(sudo apt-get); else APT_COMMAND=(apt-get); fi


# -- Install build packages.

"${APT_COMMAND[@]}" update -q
"${APT_COMMAND[@]}" install -y --no-install-recommends \
    build-essential ca-certificates curl devscripts equivs git lintian debhelper-compat pkg-config clang-22 llvm-22 libclang-22-dev libelf-dev libzstd-dev zlib1g-dev libcap-dev libcap-ng-dev libssl-dev protobuf-compiler libseccomp-dev binutils-dev cmake meson ninja-build python3 \
    "linux-image-$KERNEL_VERSION" "linux-headers-$KERNEL_VERSION"


# -- Install the Rust toolchain.

export CARGO_HOME="$repo_root/.cargo"
export RUSTUP_HOME="$repo_root/.rustup"
if [ ! -x "$CARGO_HOME/bin/rustup" ]; then
    installer="$(mktemp)"
    trap 'rm -f "$installer"' EXIT
    curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs -o "$installer"
    sh "$installer" -y --no-modify-path --profile minimal --default-toolchain stable
else
    "$CARGO_HOME/bin/rustup" toolchain install stable --profile minimal
fi

# -- Install Rust BPF build tools.

# Rust BPF bitcode must be linked with the LLVM major used by Rust.
export PATH="$CARGO_HOME/bin:$PATH"
export RUSTUP_TOOLCHAIN=stable
rustup component add rust-src --toolchain stable
rust_llvm_major="$(rustc --version --verbose | awk '/^LLVM version:/ {split($3, version, "."); print version[1]}')"
case "$rust_llvm_major" in
    21|22|23) ;;
    *)
        echo "bpf-linker 0.13.0 does not support Rust's LLVM version: $rust_llvm_major" >&2
        exit 1
        ;;
esac
"${APT_COMMAND[@]}" install -y --no-install-recommends "llvm-$rust_llvm_major-dev"
LLVM_PREFIX="/usr/lib/llvm-$rust_llvm_major" \
    cargo install bpf-linker --version 0.13.0 --locked --force \
    --no-default-features --features "llvm-$rust_llvm_major"
bpf-linker --version
