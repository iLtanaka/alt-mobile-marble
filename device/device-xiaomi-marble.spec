Name: device-xiaomi-marble
Version: 0.1
Release: alt3
Summary: Hardware configuration for Xiaomi POCO F5 (marble)
Group: System/Kernel and hardware
License: MIT
Url: https://github.com/iLtanaka/alt-mobile-marble
Source: %name-%version.tar.gz
BuildArch: noarch
BuildRequires(pre): rpm-macros-systemd
Requires: alsa-ucm-conf, hexagonrpcd, iio-sensor-proxy, libssc, systemd

%description
Device-specific ALSA routing, display startup, early module loading and
Qualcomm sensor configuration for dedicated POCO F5 images. Requires a
marble kernel, DSP firmware and sensor registry under /usr/share/qcom.

%prep
%setup

%install
ucm=%buildroot%_datadir/alsa/ucm2
install -Dm644 HiFi.conf "$ucm/Qualcomm/sm8450/xiaomi-marble/HiFi.conf"
install -Dm644 marble.conf "$ucm/conf.d/sm8450/SM8475-Xiaomi-Marble.conf"
install -Dm644 modules-load.conf %buildroot%_modulesloaddir/xiaomi-marble.conf
install -Dm644 -t %buildroot%_udevrulesdir *.rules
install -Dm644 90-xiaomi-marble-wifi.conf %buildroot%_prefix/lib/NetworkManager/conf.d/90-xiaomi-marble-wifi.conf

units=%buildroot%_unitdir
install -Dm644 hexagonrpcd-sdsp-marble.conf "$units/hexagonrpcd-sdsp.service.d/50-marble.conf"
install -Dm644 60-marble-registry.conf "$units/hexagonrpcd-sdsp.service.d/60-marble-registry.conf"
install -Dm644 iio-sensor-proxy-marble.conf "$units/iio-sensor-proxy.service.d/50-marble.conf"
install -Dm644 60-xiaomi-marble-ssc-ready.conf "$units/iio-sensor-proxy.service.d/60-xiaomi-marble-ssc-ready.conf"
install -Dm755 marble-panel-on %buildroot%_prefix/libexec/marble-panel-on
install -Dm644 marble-panel-on.service "$units/marble-panel-on.service"
mkdir -p "$units/multi-user.target.wants"
ln -s ../marble-panel-on.service "$units/multi-user.target.wants/marble-panel-on.service"

%check
sh -n marble-panel-on
test -x %buildroot%_prefix/libexec/marble-panel-on
test -f %buildroot%_unitdir/multi-user.target.wants/marble-panel-on.service

%files
%_datadir/alsa/ucm2/Qualcomm/sm8450/xiaomi-marble/
%_prefix/lib/NetworkManager/conf.d/90-xiaomi-marble-wifi.conf
%_datadir/alsa/ucm2/conf.d/sm8450/SM8475-Xiaomi-Marble.conf
%_modulesloaddir/xiaomi-marble.conf
%_udevrulesdir/81-libssc-xiaomi-marble.rules
%_udevrulesdir/90-iio-sensor-proxy-ssc-accel-proximity.rules
%_unitdir/hexagonrpcd-sdsp.service.d/*marble*.conf
%_unitdir/iio-sensor-proxy.service.d/50-marble.conf
%_unitdir/iio-sensor-proxy.service.d/60-xiaomi-marble-ssc-ready.conf
%_prefix/libexec/marble-panel-on
%_unitdir/marble-panel-on.service
%_unitdir/multi-user.target.wants/marble-panel-on.service

%changelog
* Mon Dec 14 2026 Tatsuki Tanaka <tatsuki@tanakatatsuki.dev> 0.1-alt3
- Wait for the SSC accelerometer before iio-sensor-proxy starts: the SLPI
  publishes its sensors only after it has finished with the registry.

* Mon Dec 14 2026 Tatsuki Tanaka <tatsuki@tanakatatsuki.dev> 0.1-alt2
- NetworkManager: use a stable cloned MAC address on ath11k, which reports
  an all-zero MAC address on marble.

* Mon Dec 14 2026 Tatsuki Tanaka <tatsuki@tanakatatsuki.dev> 0.1-alt1
- Initial build.
