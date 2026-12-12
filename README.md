# nemo:devel:hw:halium:16 for build.sailfishos.org

This is the OBS project tree for a Halium 16 adaptation-common project on build.sailfishos.org,
built the same way as `nemo:devel:hw:halium:14`. It also has a testing snapshot definition and the
later changes for the Volla Quintus (algiz) device project. Nothing here exists on OBS yet. piggz
creates it with `osc` using the commands below.

The first user is algiz on VollaOS 16 (Android 16 vendor, GKI android15-6.6). Any A15/A16 vendor
that needs ELF TLS in libhybris can use it too.

## Layout

```
nemo:devel:hw:halium:16/                  the new project
  _meta  _config                          copied from :14, with the name and %haliumRelease 16 changed
  <20 packages>/_service                  byte-identical to :14
  android-headers/_service                Azkali/android-headers halium-16.0 (see below)
  libhybris/                              spec + 4 PR 622 patches + pristine 0.0.5.58 tarball
  halium-android-rootfs/                  spec + update-rootfs.sh (the image is fetched, not committed)
nemo:testing:hw:halium:16:5.2/            testing snapshot of the above
  _meta  _config                          as nemo:testing:hw:halium:13:5.2, renamed
  community-adaptation-testing/_service   as in :13:5.2
nemo:devel:hw:volla:halium-algiz/         LAST STEP ONLY, see step 5
  _meta                                   path nemo:devel:hw:halium:13 -> :16
  droid-config-halium-algiz/_service      branch devel (the same file OBS has today)
  kernel-adaptation-halium-algiz/         _service + _constraints, GKI 6.6 with device modules
  droid-hal-vendor-halium-algiz/          spec Version 16.0.0 + _constraints; vendor.img.gz is not in git (see below)
  ofono-binder-plugin-ext-mtk/_service    Azkali fork, branch sfos-halium-16.0 (VoLTE fixes, see below)
nemo:testing:hw:volla:halium-algiz:5.2/
  _meta                                   path nemo:testing:hw:halium:13:5.2 -> :16:5.2
validate.sh                               offline checks: xmllint, rpmspec, git ls-remote
```

## How the existing projects are set up (public OBS API, 2026-12-11)

- `nemo:devel:hw:halium:13` and `:14` have one repository, `sailfish_latest_aarch64`.
  :14 builds on `nemo:devel:hw:common`, `sailfishos:latest` and `sailfishos:latest:hw-common`.
  The maintainers are mal and piggz, and :16 keeps them.
- `_config` is the libhybris `Prefer:` lines plus `%haliumRelease`.
- No package uses `_link`/`_aggregate`. Each package is its own `tar_git` `_service`, unpinned, and
  halium-android-rootfs is a spec plus an uploaded `android-rootfs.img.xz`.
- Testing snapshots are separate projects named `nemo:testing:hw:<prj>:<MAJ.MIN>`, for example
  `nemo:testing:hw:halium:13:5.0` and `:5.2`, and the kickstarts use `@RELEASEMAJMIN@`. Each has one repository,
  `sailfishos_<MAJ.MIN>_aarch64`, on `nemo:testing:hw:common`, `sailfishos:<MAJ.MIN>` and
  `sailfishos:<MAJ.MIN>:hw-common`. piggz is the only maintainer. `_config` is the same as devel.
  Packages arrive by `osc copypac` from devel, and the history says
  "osc copypac from project:nemo:devel:hw:halium:13 package:libhybris revision:17". The
  `community-adaptation-devel` package becomes `community-adaptation-testing` (same repo and branch).
  Device testing projects follow the same pattern, for example `nemo:testing:hw:volla:halium-algiz:5.2`
  on `nemo:testing:hw:halium:13:5.2`.
- Device projects don't build the kernel. `droid-hal-halium-<dev>` uploads a ready-made
  `kernel-adaptation-*.rpm`. The vendor image is a spec plus an uploaded `vendor.img.gz`.
- The sailfishos:5.2 prjconf sets `Release: 1.<CI_CNT>.<B_CNT>.bso`, so OBS ignores spec Release tags.

## Packages

| Package | State | Source |
|---|---|---|
| community-adaptation-devel, droid-config-halium, libgbinder-radio, libsfosdevenc, mce-plugin-libhybris, ngfd-plugin-droid-vibrator, ofono-binder-plugin, ofono-binder-plugin-ext-mtk, parse-android-dynparts, pulseaudio-modules-droid, pulseaudio-modules-droid-hidl, qt5-qpa-hwcomposer-plugin, sailfish-device-encryption-community (+generator, service, settings, wizard), sailfish-fpd-community, systemd-ask-password-gui, tls-padding | copy of :14 | same `_service` |
| android-headers | new source | github.com/Azkali/android-headers `halium-16.0` |
| libhybris | changed | 0.0.5.58 + libhybris/libhybris PR 622 |
| halium-android-rootfs | changed | UBports CI `generic_arm64/halium-16.0`, refreshed with update-rootfs.sh |

### android-headers
This is Halium/android-headers `halium-16.0` (217a38e) with an added `rpm/android-headers.spec`. The spec is
a copy of the NotKit spec that :13/:14 build (df71a52), with the same name and `Provides: droid-hal-devel`,
headers in `/usr/include/android`, `android-headers.pc` (`-I/usr/include/android`) and
`/usr/include/droid-devel/hw-release.vars`. Consumers build without changes.
The content of that branch is NotKit's API 30 header set unchanged, plus the NDK `camera/` and `media/`
headers (`android-version.h` still says 11.0). It is a superset, not Android 16 headers.
The repo lives in the user's namespace for now. piggz may move it to a community org and update the URL.

### libhybris: two ways to ship it
- **A. In this tree (default, verified).** `libhybris-0.0.5.58.tar.bz2` is what `tar_git` makes from
  mer-hybris/libhybris tag 0.0.5.58 (2b39e63, submodule 02f9f62), unchanged. `libhybris.spec` adds
  `Patch0-3` (PR 622, head e958253) and `%autosetup -p1`.
- **B. Git, through `tar_git` as for every other package.** Replace the three source files with:
  ```xml
  <services>
   <service name="tar_git">
    <param name="url">https://github.com/Azkali/libhybris-packaging.git</param>
    <param name="branch">sfos-0.0.5.58-tls</param>
    <param name="revision"></param>
    <param name="token"/>
    <param name="debian">N</param>
    <param name="dumb">N</param>
   </service>
  </services>
  ```
  Azkali/libhybris-packaging is the mer-hybris packaging repo at 0.0.5.58 plus 2 commits (spec Version/Release,
  submodule moved). Its submodule points at Azkali/libhybris `sfos-0.0.5.58-tls`, which is 02f9f62 plus
  the 4 PR 622 commits (f371dc2).

Both give the same tree. Once PR 622 lands in mer-hybris, go back to the :14 `_service` with a new tag.
At runtime libhybris needs `GLIBC_TUNABLES=glibc.rtld.optional_static_tls=4096`, which
droid-config-halium-algiz sets.

### halium-android-rootfs
`update-rootfs.sh` fetches the latest successful build of the UBports CI job
`generic_arm64/halium-16.0`. It takes `system/var/lib/lxc/android/android-rootfs.img`, xz-compresses it,
writes `VERSION` (CI build, build.prop fingerprint, whether libbiometry_fp_api.so is present, sha256s) and adds a spec `%changelog` entry. If
`VERSION` already names that build it exits without changes, so a cron job can run it.
UBT's `deviceinfo_halium_version=15` uses this same job (halium-generic-adaptation-build-tools,
`prepare-fake-ota.sh`: `15|16)`). Build 160 is
`halium/lineage_halium_arm64/halium_arm64:16/BP4A.251205.006/158`, SDK 36. It ships droidmedia and the
VNDK v34 apex, and its libc++ exports `__libcpp_verbose_abort`, which libGLES_meow.so needs and the Halium 14 system lacks.
The :14 image is `lineage_halium_arm64:14/.../582`, matching the daily `halium-14.0` CI build number,
so :14 most likely uses the same source.

#### Fingerprint (droid-biometry-fp)
sailfish-fpd-community `Requires: droid-biometry-fp`. On halium:13/:14 the rootfs package
provides it because the GSI contains `/system/lib64/libbiometry_fp_api.so` (and lib/). The GSI also
has the fingerprint@2.1/2.2/2.3 HIDL libraries it links against. That library is not from
sailfish-fpd-community's own `android/hybris` copy. It is built by UBports biometryd
(`gitlab.com/ubports/development/core/biometryd`, `android/hybris/Android.mk`), which the Halium manifest
pulls in: `Halium/android` `snippets/halium.xml` on halium-14.0 has
`<project path="vendor/halium/biometryd" name="ubports/development/core/biometryd" revision="main" remote="gitlab" />`,
and `Halium/android_vendor_halium_config` `halium.mk` adds `libbiometry_fp_api` to PRODUCT_PACKAGES.
On halium-16.0, `halium.mk` still lists it, but commit 7f42ec4 ("snippets/halium: point branches
to halium-16.0") commented the biometryd project out. So GSI build 160 has neither the library nor the
fingerprint HIDL libraries, and the 16.0 spec no longer claims `droid-biometry-fp`.

The fix belongs in Halium. Uncomment that line in `Halium/android` halium-16.0, check that
libbiometry_fp_api builds against Android 16 (it needs libhidlbase/libhidltransport, which the GSI still
has, and fingerprint@2.1-2.3), and let the daily CI produce the next image. When `update-rootfs.sh`
records `biometry_fp=yes` in VERSION, put the `Provides:` line back. A separate package that reuses the
:14 binary is not used here. It was built against Android 14 system libraries and would also have to
carry the three fingerprint HIDL libraries. The algiz VollaOS 16 vendor still serves HIDL
`android.hardware.biometrics.fingerprint@2.3`, so the HIDL client fits this device once it is built.
Until then, any device pattern that `Requires: sailfish-fpd-community` (algiz halium-16.0 does) will not
resolve against :16. Drop that requirement from the pattern for now.

## Commands for piggz

`$T` is this directory. `osc` points at `https://build.sailfishos.org`.

```sh
# 1. devel project
osc meta prj     nemo:devel:hw:halium:16 -F $T/nemo:devel:hw:halium:16/_meta
osc meta prjconf nemo:devel:hw:halium:16 -F $T/nemo:devel:hw:halium:16/_config

# 2. unchanged packages, server-side copy from :14
for p in community-adaptation-devel droid-config-halium libgbinder-radio libsfosdevenc \
  mce-plugin-libhybris ngfd-plugin-droid-vibrator ofono-binder-plugin ofono-binder-plugin-ext-mtk \
  parse-android-dynparts pulseaudio-modules-droid pulseaudio-modules-droid-hidl \
  qt5-qpa-hwcomposer-plugin sailfish-device-encryption-community \
  sailfish-device-encryption-community-generator sailfish-device-encryption-community-service \
  sailfish-device-encryption-community-settings sailfish-device-encryption-community-wizard \
  sailfish-fpd-community systemd-ask-password-gui tls-padding; do
  osc copypac nemo:devel:hw:halium:14 $p nemo:devel:hw:halium:16
done

# 3. new/changed packages
mkdir -p ~/obs && cd ~/obs && osc co nemo:devel:hw:halium:16 && cd nemo:devel:hw:halium:16
for p in android-headers libhybris halium-android-rootfs; do osc mkpac $p; done
cp $T/nemo:devel:hw:halium:16/android-headers/* android-headers/
cp $T/nemo:devel:hw:halium:16/libhybris/* libhybris/
cp $T/nemo:devel:hw:halium:16/halium-android-rootfs/*.spec halium-android-rootfs/
$T/nemo:devel:hw:halium:16/halium-android-rootfs/update-rootfs.sh halium-android-rootfs   # image + VERSION
for p in android-headers libhybris halium-android-rootfs; do (cd $p && osc add *); done
osc ci -m "halium 16: android-headers, libhybris with ELF TLS (PR 622), Halium 16 GSI rootfs"

# later rootfs refreshes, from the checkout:
#   $T/nemo:devel:hw:halium:16/halium-android-rootfs/update-rootfs.sh halium-android-rootfs && osc ci halium-android-rootfs

# 4. testing snapshot for 5.2, once :16 builds (repeat for later releases with the new MAJ.MIN)
TP=nemo:testing:hw:halium:16:5.2
osc meta prj     $TP -F $T/$TP/_meta
osc meta prjconf $TP -F $T/$TP/_config
# community-adaptation-testing first, while the checkout is still empty (no rootfs image download)
cd ~/obs && osc co $TP && cd $TP
osc mkpac community-adaptation-testing
cp $T/$TP/community-adaptation-testing/_service community-adaptation-testing/
(cd community-adaptation-testing && osc add _service && osc ci -m "community-adaptation-testing")
# everything else from devel, as for :13:5.2
for p in $(osc ls nemo:devel:hw:halium:16 | grep -vx community-adaptation-devel); do
  osc copypac nemo:devel:hw:halium:16 $p $TP
done
osc ls $TP | wc -l    # 24: the 23 devel packages without community-adaptation-devel, plus -testing
```

Unlike :13:5.2, which has neither, this snapshot carries `libgbinder-radio` and `ofono-binder-plugin`,
because :14 and :16 build them. They build against sailfishos:5.2 (ofono-binder-plugin 1.1.44 needs
libgbinder >= 1.1.49, libgbinder-radio >= 1.6.5 and ofono >= 1.29+git8; 5.2.0.22 has 1.1.53, 1.6.6
and 1.29+git13). They replace the 1.1.28 that 5.2.0.22 ships in adaptation-common.

### 5. Last step: algiz device projects

Do this only after the algiz `halium-16.0` work is merged to droid-config-halium-algiz `devel` and
the port is done. Until then nothing changes in `nemo:devel:hw:volla:halium-algiz` or its testing
project, and algiz devel users stay on :13.

Before that, droid-config-halium-algiz needs both kickstarts on :16 (see "Still open" 4).

```sh
# 5a. device devel project. Each package is checked out on its own, so only vendor.img.gz is downloaded.
P=nemo:devel:hw:volla:halium-algiz
osc meta prj $P -F $T/$P/_meta
osc service remoterun $P droid-config-halium-algiz   # devel, unchanged _service
cd ~/obs

# kernel, built on OBS (new package: _service + _constraints)
printf '<package name="kernel-adaptation-halium-algiz" project="%s"><title/><description/></package>\n' $P |
  osc meta pkg $P kernel-adaptation-halium-algiz -F -
osc co $P kernel-adaptation-halium-algiz
cp $T/$P/kernel-adaptation-halium-algiz/{_service,_constraints} $P/kernel-adaptation-halium-algiz/
(cd $P/kernel-adaptation-halium-algiz && osc add _service _constraints && osc ci -m "GKI 6.6 kernel with the mt6877 device modules")
# the 4.19 kernel RPM uploaded in droid-hal-halium-algiz would publish a second kernel-adaptation-halium-algiz
osc rdelete $P droid-hal-halium-algiz -m "kernel-adaptation-halium-algiz is built on OBS now"

# ofono-binder-plugin-ext-mtk: the package exists (piggz hangup-hack), switch its _service to the fork
osc co $P ofono-binder-plugin-ext-mtk
cp $T/$P/ofono-binder-plugin-ext-mtk/_service $P/ofono-binder-plugin-ext-mtk/
(cd $P/ofono-binder-plugin-ext-mtk && osc ci -m "ofono-binder-plugin-ext-mtk from the sfos-halium-16.0 fork")

# droid-hal-vendor-halium-algiz: 16.0.0 spec + VollaOS 16 vendor.img.gz (handed over by the user)
osc co $P droid-hal-vendor-halium-algiz
cd $P/droid-hal-vendor-halium-algiz
cp $T/$P/droid-hal-vendor-halium-algiz/droid-hal-vendor-halium-algiz.spec .
cp /path/to/vendor.img.gz vendor.img.gz
echo "2429822bd894a7e4d742bc06afec7f7b8c3e1dc9a8462ba4ff022cedaed60e0b  vendor.img.gz" | sha256sum -c
osc ci -m "VollaOS 16 (20261124) vendor image, version 16.0.0"
cd ~/obs

# 5b. device testing snapshot, after step 4 and once 5a builds
TP=nemo:testing:hw:volla:halium-algiz:5.2
osc meta prj $TP -F $T/$TP/_meta
osc rdelete $TP droid-hal-halium-algiz -m "kernel-adaptation-halium-algiz is built on OBS now"
for p in $(osc ls $P); do
  osc copypac $P $p $TP     # also adds kernel-adaptation-halium-algiz and ofono-binder-plugin-ext-mtk
done
osc ls $TP    # droid-config, droid-hal-vendor, droid-hal-version, kernel-adaptation, ofono-binder-plugin-ext-mtk
```

`osc copypac` copies every source file of a package, so `_constraints` (kernel and vendor) and the
uploaded `vendor.img.gz` come along. The snapshot has no `_config`, the same as today.

If the OBS kernel has not booted by then, keep droid-hal-halium-algiz instead. Skip the kernel
package and the two `rdelete` lines, and swap the RPM in droid-hal-halium-algiz: `osc rm` the 4.19
one, then `osc add` an offline-built `kernel-adaptation-halium-algiz-6.6.138-*.aarch64.rpm`.
Never keep both, because both publish `kernel-adaptation-halium-algiz`.

The kernel: `kernel-adaptation-halium-algiz/_service` builds GKI android15-6.6 and the mt6877
device modules from github.com/Azkali/kernel-adaptation-halium-algiz, branch `halium-16.0`. It
uses the `gki-external-modules` branch of github.com/Azkali/kernel-adaptation-simplified as a
submodule (see "External modules" in that README). Once that branch is merged into
HelloVolla/kernel-adaptation-simplified, drop the top commit of the algiz branch and point the
`_service` back at HelloVolla.

- Built offline in the SailfishOS 5.0.0.43 aarch64 target: 22 min on 10 native cores, 10 GB disk,
  15 GB peak memory, hence the `_constraints`. Under qemu it would take hours.
- 443 of the 447 modules of the UBT build. `fpsgo`, `cpuqos_ext`, `eas_ext` and `mtk_em` need lld.
- Not run on OBS and not booted yet. Until it has booted, use the RPM upload fallback in step 5.

ofono-binder-plugin-ext-mtk: the device project builds its own copy from
github.com/Azkali/ofono-binder-plugin-ext-mtk, branch `sfos-halium-16.0`. That is the UBports `main`
plus the fixes VoLTE needs on the algiz Android 16 RIL (setWifiEnabled flags, and the IMS call
answer/hangup once verified). The branch name keeps the tar_git version
(`1.0.0+sfos.halium.16.0.<date>.<sha>`) above the common package (`1.0.0+main...`), so zypper
keeps ours when both repos are enabled. Drop the package once UBports `main` has the same fixes.

### droid-hal-vendor-halium-algiz: the VollaOS 16 vendor image

Same layout as the package on OBS today (and ansuz, vidofnir): the spec plus an uploaded
`vendor.img.gz` and the same `_constraints`. Only the image and the spec Version change
(1.0.0 -> 16.0.0). The image is too big for git. It is kept on azkali.volla in
`~/claude-builds/algiz-sfos/obs-upload/` with a `MANIFEST` and `SHA256SUMS`, and the user hands it over.

| | |
|---|---|
| Source | `volla-16.0-20261124-stable-SPFLASH-algiz.zip` (3012422170 B, sha256 `f6668a76e5d5ca7a0e539cf500c417ec315fad473d0ff834f8a7f9068a1d42c4`) |
| | member `super.img`, sparse (sha256 `0f797ba1ec09d22585d02bb7a7bdaa387d252b5ef6216299c52fb94c61d74249`) |
| Partition | `vendor_a` of `mediatek_dynamic_partitions_a` (every `_b` partition is empty), ext4, 831320064 B |
| `vendor.img` | sha256 `646df3071adac9d3fb5336192db1aaa88f371d71aca984cac35e19fe48637adb`, the same image test image v2 uses |
| `vendor.img.gz` | `gzip -9 -n`, 411590306 B, sha256 `2429822bd894a7e4d742bc06afec7f7b8c3e1dc9a8462ba4ff022cedaed60e0b`, md5 `4bcf829ff23b5b2efa8067442fa35354` |
| Vendor fingerprint | `Volla/algiz/algiz:15/AP3A.240905.015.A2/1:user/test-keys` (VollaOS 16 ships this A15-tagged vendor; the dlkm partitions say `algiz:16/BP4A.251205.006/41-volla-16.0`) |

The image is the byte range of the `vendor_a` LP extents in the unsparsed super, checked against
a fresh `unzip` + `simg2img` of the zip (`obs-upload/tools/lpcheck.py`). The dlkm images are next
to it in `obs-upload/optional-dlkm/`, but no spec uses them (see "dlkm partitions").

### dlkm partitions: not packaged

VollaOS 16 has `vendor_dlkm` (178 modules), `system_dlkm` (78 GKI modules) and `odm_dlkm` (only
`build.prop`). Test image v2 puts the stock ones in super next to `system_b`, and dc links
`/vendor_dlkm` etc. to `/android/...` so `mount-android.sh` mounts them. The vendor `init.insmod.sh`
then runs `modprobe -a -d <dir>` on each `modules.load`. With the OBS kernel they are not needed, and
packaging them would not help:

- The OBS kernel RPM ships 443 modules. Every entry of the stock `vendor_dlkm` `modules.load` (164) is
  among them except `fpsgo`, `cpuqos_ext`, `eas_ext`, `mtk_em`. Every `system_dlkm` entry (78) is too,
  except `tls`, which neither the UBT nor the OBS build has (`CONFIG_TLS` is off).
- The stock modules do not load into the OBS kernel. They are built for `6.6.89-android15-8`. The
  `module_layout` CRC differs from the OBS `Module.symvers`, so the kernel refuses all of them, and
  `clk-disable-unused` has 9 more CRC mismatches. On top of that, stock `fpsgo.ko` has kCFI checks
  and the OBS kernel has no kCFI (clang 15, no lld).
- Without dlkm partitions nothing fails at boot. `mount-android.sh` skips a partition that is in
  neither super nor `/var/lib/lxc/android/<label>.img`, and `init.insmod.sh` skips a directory without
  `modules.load`, then still sets `vendor.all.modules.ready`. A release-style super (5.2.0.22: only
  `system_a`, filling the `sailfish` group) has no dlkm partitions, and `flash.sh` writes all of super.

If some partition is needed after all, `mount-android.sh` already mounts `/var/lib/lxc/android/vendor_dlkm.img`.
A second spec like the vendor one would cover it, but only with modules built for the same kernel.

**A first OBS-built image** would contain: kernel-adaptation-halium-algiz 6.6.138-4k-halium-algiz
(boot, init_boot and vendor_boot images, plus 443 modules in `/lib/modules`), droid-hal-vendor-img 16.0.0
(VollaOS 16 vendor), halium-android-rootfs (Halium 16 GSI 160), libhybris with ELF TLS, droid-config-halium-algiz
`devel` (once halium-16.0 is merged), and the ext-mtk fork. Super has only `system_a`.

**What could break** (none of it is tested; the phone has only run the UBT kernel):
- The kernel has not booted yet. Compared to UBT it has no LTO, kCFI, BTF, compat vDSO or RELR.
  Keep the UBT/stock boot images around for rollback.
- `clk-disable-unused` and `mtk-pm-domain-disable-unused` are blacklisted in dc `modprobe.d/algiz.conf`
  so that the container loads them last from vendor_dlkm. Without vendor_dlkm, nothing loads them, and
  unused clocks and power domains stay on (battery, heat, maybe the clkchk suspend abort). dc needs a
  unit that runs `modprobe clk-disable-unused mtk-pm-domain-disable-unused` (an explicit modprobe ignores
  the blacklist) after `vendor.all.modules.ready`.
- dc `modules-load.d/algiz.conf` lists `fpsgo`, `cpuqos_ext` and `eas_ext`, which the OBS kernel lacks,
  so `systemd-modules-load.service` fails. Drop them from the list, or build them (lld on OBS, or
  decompressed MediaTek blobs plus an LTO guard). Without them there is no FPSGO frame pacing and no
  MediaTek EAS/CPU QoS extensions. That is a performance issue, not a boot issue. The vendor
  `insmod /vendor/lib/modules/fpsgo.ko` in init.mt6877.rc just fails.
- `/lib/modules/<ver>/build` is a dangling link to the build directory. It is harmless.

## What was verified

- `validate.sh` checks every `_meta`/`_service`/`_constraints` with `xmllint` and every spec with `rpmspec -P`,
  and resolves every `_service` with `git ls-remote`. `Azkali/android-headers` and the algiz
  kernel placeholder only resolve once those are pushed.
- libhybris option A: `rpmbuild -bp` on the host and in `coderus/sailfishos-platform-sdk:5.0.0.43`
  applies the 4 patches with fuzz 0. The tree matches f371dc2 file for file (782 files). This is
  the code that runs on the phone.
- android-headers + libhybris: built in the SDK image (target SailfishOS-5.0.0.43-aarch64) with no
  halium repo, so `droid-hal-devel` can only come from the new android-headers RPM. android-headers
  built, and libhybris (option B tree, f371dc2) then built all 26 RPMs against it in a fresh snapshot,
  with no new compiler warnings compared to the halium:14 headers build. The new RPM's payload
  matches the OBS halium:14 android-headers RPM file for file, apart from the added `camera/` (9) and
  `media/` (11) entries. The one difference is the `.pc` Version, which tar_git rewrites on OBS
  the same way it does for :14.
- update-rootfs.sh: run end to end on 2026-12-11. It fetched CI build 160 and wrote VERSION and the changelog.
  A second run was a no-op, and `rpmbuild -bb` of the spec produces `/var/lib/lxc/android/android-rootfs.img`.
- droid-hal-vendor-halium-algiz: `rpmbuild -bb` of the 16.0.0 spec with the vendor.img.gz above, in the
  SailfishOS 5.0.0.43 aarch64 target (native docker, `--network none`), gives
  `droid-hal-vendor-img-halium-algiz-16.0.0-0.noarch.rpm` (231 MB, zstd). Its
  `/var/lib/lxc/android/vendor.img` has the vendor_a sha256.

## Open items for piggz

1. **ofono-binder-plugin >= 1.1.29 in nemo:devel:hw:halium:16.** 1.1.28 answers calls on the AIDL
   IRadioVoice with the HIDL request code 39 (`RADIO_REQ_ACCEPT_CALL`). On AIDL, 39 is
   `switchWaitingOrHoldingAndActive`, so the RIL sends `AT+CHLD=2` and an incoming VoLTE call is never
   answered. mer-hybris/ofono-binder-plugin aeb396b ("Separate plugin logic from binder API specifics")
   fixes it. 1.1.29 is the first tag that has it.
   - `nemo:devel:hw:halium:16/ofono-binder-plugin/_service` is the :14 file: branch `master`, empty
     `revision`. tar_git builds the branch tip, which is tag 1.1.44 (89e78ff) today. :14 already builds
     1.1.44 (service run 2026-12-08), and the step 2 `copypac` from :14 brings it along. No revision
     bump and no tree change are needed.
   - To refresh later: `osc service remoterun nemo:devel:hw:halium:16 ofono-binder-plugin`.
   - Check after step 2: `osc api "/source/nemo:devel:hw:halium:16/ofono-binder-plugin?expand=1" | grep tar.bz2`
     must name 1.1.29 or later.
   - To pin exactly 1.1.29 instead, set `<param name="revision">1.1.29</param>` in that `_service`
     (the tag resolves, and `validate.sh` checks tags) and run the service.
   - Step 4 copies it into `nemo:testing:hw:halium:16:5.2`, which overrides the 1.1.28 in the 5.2
     adaptation-common repo. Rebuild ofono-binder-plugin-ext-mtk after it, against the new
     `libofonobinderpluginext`. OBS does that by itself when both are in the same project chain.
   - Today the phone runs 1.1.28 from 5.2.0.22 adaptation-common, because :13 does not build ofono-binder-plugin.

1. **Vendor image upload.** vendor.img.gz is made and the spec builds (see "droid-hal-vendor-halium-algiz").
   It still has to be handed to piggz and committed in step 5.
2. **Audio.** The A16 vendor is AIDL-only for audio. :14 carries only pulseaudio-modules-droid(-hidl),
   and no AIDL variant was found on mer-hybris.
3. **Fingerprint.** Halium must re-enable biometryd in the halium-16.0 manifest (see "Fingerprint" above),
   and then the 16.0 rootfs spec can provide `droid-biometry-fp` again.
4. **Kickstarts.** droid-config-halium-algiz `halium-16.0` on HelloVolla already has gbinder ApiLevel 36
   (bdb267c), but both kickstarts there still use halium:13. Local commit d6806e5 (not pushed) moves the devel
   kickstart to `nemo:/devel:/hw:/halium:/16`. The testing kickstart still needs
   `nemo:/testing:/hw:/halium:/16:/@RELEASEMAJMIN@/sailfishos_@RELEASEMAJMIN@_@ARCH@/`. Both must be on `devel` before step 5.
5. **dc for the OBS kernel.** Load `clk-disable-unused` and `mtk-pm-domain-disable-unused` from the rootfs,
   and drop `fpsgo`, `cpuqos_ext` and `eas_ext` from `modules-load.d` (see "dlkm partitions").
