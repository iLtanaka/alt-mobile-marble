#!/bin/sh
# Run as an ordinary user in an ALT build environment.
set -eu
rpmfile=${1:?pass the path to the device RPM}
rpm -K "$rpmfile"
test "$(rpm -qp --qf '%{NAME}.%{ARCH}' "$rpmfile")" = device-xiaomi-marble.noarch
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
rpm2cpio "$rpmfile" > "$tmp/payload"
(
    cd "$tmp"
    cpio -id < payload
    udevadm verify usr/lib/udev/rules.d/*.rules
    u=usr/lib/systemd/system
    test -f "$u/multi-user.target.wants/marble-panel-on.service"
    test -x usr/libexec/marble-panel-on
    grep -Fx 'ExecStart=/usr/libexec/marble-panel-on' "$u/marble-panel-on.service"
    grep -F ' -R /usr/share/qcom/' "$u/hexagonrpcd-sdsp.service.d/60-marble-registry.conf"
    test -s usr/share/alsa/ucm2/Qualcomm/sm8450/xiaomi-marble/HiFi.conf
    if grep -rE '/usr/local/|qbootctl|/dev/block/' usr; then exit 1; fi
    test -s usr/lib/NetworkManager/conf.d/90-xiaomi-marble-wifi.conf
    test ! -e etc
    test ! -e usr/lib/firmware
)
