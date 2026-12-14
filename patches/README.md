# Userspace patches

Patches against ALT Sisyphus packages that the POCO F5 needs.

| Patch | Package | Purpose |
|---|---|---|
| `libqmi-1.38.0-loc-client-identification.patch` | libqmi 1.38.0 | Models the client identification TLVs of QMI LOC Register Events (patch by Jorijn van der Graaf). |
| `ModemManager-1.24.2-loc-afw-client.patch` | ModemManager 1.24.2 | Backport of ModemManager MR !1463: register as an application framework (AFW) client before QMI_LOC_START. The SM7475 GNSS engine rejects positioning for other clients. Needs the libqmi patch. |
| `iio-sensor-proxy-3.9-ssc-aarch64.patch` | iio-sensor-proxy 3.9 (spec) | Enables the existing `ssc_support` Meson switch on aarch64, so sensors served by the SLPI through libssc are found. |

The libqmi and ModemManager patches apply to the upstream sources with
`patch -p1`. The iio-sensor-proxy patch applies to the spec of the
3.9-alt1 source package with `git apply`.

Status: with the libqmi and ModemManager patches the GNSS engine starts; a
position fix outdoors is not yet verified. The iio-sensor-proxy %check runs
`test_ssc_light`, which talks to a real SLPI; run it in hasher, not on the
phone.
