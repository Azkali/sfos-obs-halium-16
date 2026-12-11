#!/bin/bash
# Fetch the latest Halium 16 GSI system image from UBports CI and turn it into
# the android-rootfs.img.xz this package ships. Records where it came from in
# VERSION and in the spec %changelog. Run it from an osc checkout, then `osc ci`.
#
# usage: update-rootfs.sh [-f] [-b <build>] [outdir]
#   -f          refresh even if VERSION already names this build
#   -b <build>  take a given CI build number instead of lastSuccessfulBuild
#   outdir      package dir to update, e.g. an osc checkout (default: this script's directory)
# needs: curl, python3, tar, xz, debugfs (e2fsprogs), sha256sum
set -euo pipefail
PATH=$PATH:/usr/sbin:/sbin

JOB='https://ci.ubports.com/job/UBportsCommunityPortsJenkinsCI/job/ubports%252Fporting%252Fcommunity-ports%252Fjenkins-ci%252Fgeneric_arm64/job/halium-16.0'
ARTIFACT=halium_halium_arm64.tar.xz
IMG_PATH=system/var/lib/lxc/android/android-rootfs.img
SPEC=halium-android-rootfs.spec

here=$(cd "$(dirname "$0")" && pwd)
force=0
build=
while getopts fb: opt; do
    case $opt in
        f) force=1 ;;
        b) build=$OPTARG ;;
        *) exit 1 ;;
    esac
done
shift $((OPTIND - 1))
out=$(mkdir -p "${1:-$here}" && cd "${1:-$here}" && pwd)

if [ -z "$build" ]; then
    build=$(curl -sfL "$JOB/lastSuccessfulBuild/api/json?tree=number" |
            python3 -c 'import json,sys; print(json.load(sys.stdin)["number"])')
fi
echo "CI build: $build"

if [ $force = 0 ] && [ -f "$out/VERSION" ] && grep -qx "ci_build=$build" "$out/VERSION"; then
    echo "already at build $build, nothing to do (use -f to redo)"
    exit 0
fi

# a checkout keeps its own spec (and changelog); only seed it when missing
[ -f "$out/$SPEC" ] || cp "$here/$SPEC" "$out/$SPEC"

work=$(mktemp -d "$out/.update-rootfs.XXXXXX")
trap 'rm -rf "$work"' EXIT

curl -sfL -o "$work/$ARTIFACT" "$JOB/$build/artifact/$ARTIFACT"
tar_sha=$(sha256sum "$work/$ARTIFACT" | cut -d' ' -f1)
tar -xJf "$work/$ARTIFACT" -C "$work" "$IMG_PATH"
img="$work/$IMG_PATH"
img_sha=$(sha256sum "$img" | cut -d' ' -f1)

fingerprint=$(debugfs -R 'cat /system/build.prop' "$img" 2>/dev/null |
              sed -n 's/^ro.system.build.fingerprint=//p')
[ -n "$fingerprint" ] || { echo "no fingerprint in /system/build.prop, refusing" >&2; exit 1; }

# sailfish-fpd-community needs the biometryd hybris library (droid-biometry-fp)
if debugfs -R stat /system/lib64/libbiometry_fp_api.so "$img" 2>/dev/null | grep -q ^Inode:; then
    biometry_fp=yes
else
    biometry_fp=no
    echo "note: no libbiometry_fp_api.so in this image, keep droid-biometry-fp out of the spec" >&2
fi

xz -T0 -6 -c "$img" > "$work/android-rootfs.img.xz"
mv "$work/android-rootfs.img.xz" "$out/android-rootfs.img.xz"
xz_sha=$(sha256sum "$out/android-rootfs.img.xz" | cut -d' ' -f1)

cat > "$out/VERSION" <<EOF
ci_job=generic_arm64/halium-16.0
ci_build=$build
fingerprint=$fingerprint
biometry_fp=$biometry_fp
artifact_sha256=$tar_sha
image_sha256=$img_sha
xz_sha256=$xz_sha
EOF

author=${CHANGELOG_AUTHOR:-"$(git config user.name 2>/dev/null || echo update-rootfs) <$(git config user.email 2>/dev/null || echo nobody@localhost)>"}
version=$(sed -n 's/^Version:[[:space:]]*//p' "$out/$SPEC")
entry="* $(LC_ALL=C date -u '+%a %b %d %Y') $author - $version
- UBports CI generic_arm64/halium-16.0 build $build
- $fingerprint
- image sha256 $img_sha
"
ENTRY=$entry python3 - "$out/$SPEC" <<'EOF'
import os, sys
path = sys.argv[1]
head, sep, tail = open(path).read().partition("%changelog")
if not sep:
    sys.exit("no %changelog in " + path)
tail = tail.lstrip("\n")
open(path, "w").write(head + "%changelog\n" + os.environ["ENTRY"] + ("\n" + tail if tail else ""))
EOF

cat "$out/VERSION"
echo "now: osc ci -m \"Halium 16 GSI, CI build $build\""
