Name:           halium-android-rootfs
Version:        16.0
Release:        0
Summary:        Halium Android roots image
License:        Apache
URL:            https://halium.org
Source:         android-rootfs.img.xz
BuildArch:      noarch
# The halium-16.0 GSI has no libbiometry_fp_api.so (biometryd is commented out in
# Halium/android snippets/halium.xml), so sailfish-fpd-community cannot work on it.
# Put this back once update-rootfs.sh reports biometry_fp=yes, see README.
#Provides:       droid-biometry-fp = 1.1.1
Provides:       droidmedia = 0.20211101.0

%description
This package contains the Halium Android root fs image

%prep
%autosetup -T -c -n %name-%version
xz -d -k %{SOURCE0}
ls -lh %{_sourcedir} 
mv %{_sourcedir}/android-rootfs.img .

%build

%install
mkdir -p %{buildroot}/var/lib/lxc/android
cp -a android-rootfs.img %{buildroot}/var/lib/lxc/android/android-rootfs.img

%files
/var/lib/lxc/android

%changelog