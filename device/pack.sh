#!/bin/sh
# Pack src/ into the source tarball of device-xiaomi-marble, reproducibly.
# Usage: device/pack.sh [OUTDIR]   (default: device/out)
set -eu
here=$(cd "$(dirname "$0")" && pwd)
spec=$here/device-xiaomi-marble.spec
name=$(sed -n 's/^Name:[[:space:]]*//p' "$spec")-$(sed -n 's/^Version:[[:space:]]*//p' "$spec")
out=${1:-$here/out}
mkdir -p "$out"
tar --sort=name --mtime=@0 --owner=0 --group=0 --numeric-owner \
	--transform "s|^src|$name|" -C "$here" -cf - src | gzip -n > "$out/$name.tar.gz"
echo "$out/$name.tar.gz"
