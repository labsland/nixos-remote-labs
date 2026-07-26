#!/usr/bin/env bash
# SPDX-License-Identifier: MIT

set -euo pipefail

repo_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$repo_dir"

nix_flags=(
  --extra-experimental-features
  "nix-command flakes"
)

nix_command=(nix "${nix_flags[@]}")

native_system="$(
  nix "${nix_flags[@]}" eval \
    --impure \
    --raw \
    --expr builtins.currentSystem
)"

case "$native_system" in
  aarch64-linux | x86_64-linux) ;;
  *)
    echo "Unsupported native system: $native_system" >&2
    echo "Run this check in an aarch64-linux or x86_64-linux Nix environment." >&2
    exit 2
    ;;
esac

service_nix_command=("${nix_command[@]}")
if [[ ! -e /dev/kvm ]]; then
  if sudo -n true 2>/dev/null; then
    nix_path="$(command -v nix)"
    service_nix_command=(
      sudo
      "$nix_path"
      "${nix_flags[@]}"
      --option
      system-features
      "benchmark big-parallel kvm nixos-test uid-range"
    )
    echo "No /dev/kvm detected; NixOS service tests will use QEMU TCG."
  else
    echo "No /dev/kvm detected and passwordless sudo is unavailable." >&2
    echo "The NixOS service check needs either KVM or a privileged, command-scoped system-features override." >&2
    exit 2
  fi
fi

echo "1/5 Building the native LDE package ($native_system)"
"${nix_command[@]}" build path:.#labdiscoveryengine --no-link

echo "2/5 Building the NixOS module-evaluation check"
"${nix_command[@]}" build \
  "path:.#checks.${native_system}.module-evaluation" \
  --no-link

echo "3/5 Running the disposable NixOS service test"
"${service_nix_command[@]}" build \
  "path:.#checks.${native_system}.service" \
  --no-link \
  --print-build-logs

echo "4/5 Running all native flake checks"
"${service_nix_command[@]}" flake check path:. --print-build-logs

echo "5/5 Evaluating the x86-64 package derivation"
"${nix_command[@]}" eval \
  path:.#packages.x86_64-linux.labdiscoveryengine.drvPath

echo "Feasibility checks passed."
