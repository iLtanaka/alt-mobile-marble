#!/bin/sh
# Development build of kernel-image-qualcomm-sm7475 on an x86_64 host, inside an
# ALT Sisyphus distrobox (see README.md), with ALT's own aarch64 cross gcc.
#
# The spec in this directory stays the native one that girar/hasher build on aarch64.
# This script derives a cross variant of it in the build tree:
#  - CROSS_COMPILE=aarch64-linux-gnu- next to every ARCH export,
#  - the CC override points at the cross gcc (keeping the spec's ccache hook),
#  - no strip/debuginfo/verify-elf on aarch64 objects (host tools can't parse them).
# The kernel-headers-modules package of a cross build carries x86_64 host tools
# (modpost, fixdep, ...): use only kernel-image from it.
#
# Usage (on the host): kernel/cross-build.sh [TOPDIR]
#   TOPDIR defaults to /tmp/alt-kbuild-$UID. The patch is expected in ./out (see
#   mk-patch.sh) and the RPMs are copied there. DISTROBOX names the container,
#   alt-kbuild by default.
set -eu
here=$(cd "$(dirname "$0")" && pwd)
top=${1:-/tmp/alt-kbuild-$(id -u)}
name=kernel-image-qualcomm-sm7475
outdir=$here/out
box=${DISTROBOX:-alt-kbuild}
# ccache: rpmbuild unpacks a fresh tree every time, so only a compiler cache avoids a
# full rebuild. The spec's own GCC_USE_CCACHE hook is kept in the cross variant.
ccache=${CCACHE_DIR:-$HOME/.cache/ccache-alt-kbuild}

ver=$(sed -n 's/^%define kernel_base_version[[:space:]]*//p' "$here/$name.spec")$(sed -n 's/^%define kernel_sublevel[[:space:]]*//p' "$here/$name.spec")
rel=$(sed -n 's/^Release:[[:space:]]*//p' "$here/$name.spec")
patch=$outdir/$name-$ver-$rel.patch

if [ -z "${CONTAINER_ID:-}" ] && [ ! -e /run/.containerenv ]; then
	[ -s "$patch" ] || { echo "missing $patch: run mk-patch.sh first" >&2; exit 1; }
	exec distrobox enter "$box" -- sh "$0" "$top"
fi

# An x86_64 ALT system has no aarch64 platform macros, so `rpmbuild --target aarch64`
# would lose the brp macros that live there. aarch64 ALT uses lib64 too, so the
# x86_64 files differ only in %_arch. Container-only change.
for p in aarch64-alt-linux aarch64-linux; do
	[ -e /usr/lib/rpm/$p/macros ] && continue
	sudo mkdir -p /usr/lib/rpm/$p
	sed 's/^%_arch\([[:space:]]*\)x86_64$/%_arch\1aarch64/' \
		/usr/lib/rpm/x86_64-${p#aarch64-}/macros | sudo tee /usr/lib/rpm/$p/macros >/dev/null
done

mkdir -p "$top/SPECS" "$top/SOURCES"
cp "$patch" "$top/SOURCES/"
{
	printf '%s\n' \
		'%brp_strip_none /' \
		'%add_verify_elf_skiplist /*' \
		'%set_debuginfo_skiplist /*' \
		''
	sed -e "s|^export ARCH=%base_arch\$|export ARCH=%base_arch CROSS_COMPILE=aarch64-linux-gnu- GCC_USE_CCACHE=1 CCACHE_DIR=$ccache CCACHE_BASEDIR=$top CCACHE_MAXSIZE=4G|" \
	    -e '/^subst .s\/CC\.\*\$(CROSS_COMPILE)gcc/s/gcc-%kgcc_version\//$(CROSS_COMPILE)gcc\//' \
	    "$here/$name.spec"
} > "$top/SPECS/$name.spec"
n=$(grep -c 'CROSS_COMPILE=aarch64-linux-gnu-' "$top/SPECS/$name.spec")
[ "$n" -ge 3 ] || { echo "cross edits did not apply ($n)" >&2; exit 1; }
grep -q 'GCC_USE_CCACHE:+ccache}) $(CROSS_COMPILE)gcc/g' "$top/SPECS/$name.spec" ||
	{ echo "CC override edit did not apply" >&2; exit 1; }
mkdir -p "$ccache"

rpmbuild -bb --nodeps --target aarch64 \
	--define "_topdir $top" \
	"$top/SPECS/$name.spec"
mkdir -p "$outdir"
cp -v "$top"/RPMS/aarch64/*-sm7475-"$ver"-"$rel".aarch64.rpm "$outdir/"
