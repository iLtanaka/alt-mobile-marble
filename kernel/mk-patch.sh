#!/bin/sh
# Write the gear patch for kernel-image-qualcomm-sm7475: the linux-marble tree
# at REF as a diff against v7.3, the tree that kernel-source-7.3 packs.
#
# Usage: mk-patch.sh KERNEL_TREE [REF] [OUTDIR]
#   KERNEL_TREE  a linux-marble clone that also has the v7.3 tag
#   REF          defaults to marble-7.3
#   OUTDIR       defaults to ./out
set -eu
here=$(cd "$(dirname "$0")" && pwd)
tree=${1:?usage: mk-patch.sh KERNEL_TREE [REF] [OUTDIR]}
ref=${2:-marble-7.3}
out=${3:-$here/out}
spec=$here/kernel-image-qualcomm-sm7475.spec
name=$(sed -n 's/^Name:[[:space:]]*//p' "$spec")
ver=$(sed -n 's/^%define kernel_base_version[[:space:]]*//p' "$spec")$(sed -n 's/^%define kernel_sublevel[[:space:]]*//p' "$spec")
rel=$(sed -n 's/^Release:[[:space:]]*//p' "$spec")
mkver=$(git -C "$tree" show "$ref:Makefile" | awk '/^VERSION/{v=$3} /^PATCHLEVEL/{p=$3} /^SUBLEVEL/{s=$3} END{print v"."p"."s}')
[ "$mkver" = "$ver" ] || { echo "Makefile says $mkver, spec says $ver" >&2; exit 1; }
# patch(1) cannot apply binary changes
if git -C "$tree" diff --numstat v7.3 "$ref" | awk '$1=="-"{f=1} END{exit !f}'; then
	echo "binary changes in v7.3..$ref" >&2; exit 1
fi
mkdir -p "$out"
p=$out/$name-$ver-$rel.patch
git -C "$tree" diff --no-renames --no-color v7.3 "$ref" > "$p"
echo "$p ($(du -h "$p" | cut -f1), $(git -C "$tree" rev-parse --short "$ref"))"
