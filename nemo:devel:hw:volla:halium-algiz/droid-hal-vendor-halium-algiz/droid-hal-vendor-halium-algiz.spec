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