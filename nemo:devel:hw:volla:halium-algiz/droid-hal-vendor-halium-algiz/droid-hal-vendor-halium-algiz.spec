Name:           droid-hal-vendor-img-halium-algiz
Version:        16.0.0
Release:        0
Summary:        Volla Quintus vendor image (VollaOS 16)
License:        Proprietary
URL:            https://volla.online
Source:         vendor.img.gz
BuildArch:      noarch


%description
This package contains the Volla Quintus vendor image (VollaOS 16)

%prep
%setup -c -n %name-%version

%build

%install
mkdir -p %{buildroot}/var/lib/lxc/android/
cp -a %{SOURCE0} %{buildroot}/var/lib/lxc/android/
gunzip %{buildroot}/var/lib/lxc/android/vendor.img.gz

%files
/var/lib/lxc/android/vendor.img

%changelog
* Sat Dec 12 2026 Azkali Manad <a.ffcc7@gmail.com> - 16.0.0
- vendor_a from volla-16.0-20261124-stable-SPFLASH-algiz.zip super.img
  (vendor.img sha256 646df3071adac9d3fb5336192db1aaa88f371d71aca984cac35e19fe48637adb)