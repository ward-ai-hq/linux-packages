#!/bin/sh
# Builds the signed apt and dnf repositories from the packages of one Ward release.
# Needs apt-ftparchive, createrepo_c, curl and gpg, and the armored private key in GPG_PRIVATE_KEY.
#
#   GPG_PRIVATE_KEY=... ./build.sh <version> <output dir>
set -eu

[ $# -eq 2 ] || { echo "usage: $0 <version> <output dir>" >&2; exit 2; }
version=$1
out=$2
echo "$version" | grep -Eqx '[0-9]+\.[0-9]+\.[0-9]+' || { echo "not a version: $version" >&2; exit 2; }
[ ! -e "$out" ] || { echo "$out already exists" >&2; exit 2; }
here=$(cd "$(dirname "$0")" && pwd)

GNUPGHOME=$(mktemp -d)
export GNUPGHOME
trap 'gpgconf --kill all; rm -rf "$GNUPGHOME"' EXIT INT TERM
printf '%s\n' "$GPG_PRIVATE_KEY" | gpg --batch --quiet --import
unset GPG_PRIVATE_KEY

mkdir -p "$out/deb/pool/$version" "$out/rpm/$version"
cp "$here"/static/* "$out/"
gpg --batch --armor --export > "$out/ward.asc"
# The site offers the key that users already trust, or nothing.
if [ -f "$here/ward.asc" ]; then
  cmp "$here/ward.asc" "$out/ward.asc" || { echo "the private key is not the one of ward.asc" >&2; exit 1; }
fi

fetch() {
  for arch in x86_64 aarch64; do
    for file in "ward-linux-$arch.$1" "ward-linux-$arch.$1.sha256"; do
      curl -fsSL --connect-timeout 15 --max-time 60 --retry 3 -o "$2/$file" "https://github.com/RicardoRB/ward-ai/releases/download/v$version/$file"
    done
    (cd "$2" && sha256sum -c "ward-linux-$arch.$1.sha256" && rm "ward-linux-$arch.$1.sha256")
  done
}
fetch deb "$out/deb/pool/$version"
# apt-ftparchive picks the packages of an architecture by the end of the file name.
mv "$out/deb/pool/$version/ward-linux-x86_64.deb" "$out/deb/pool/$version/ward_${version}_amd64.deb"
mv "$out/deb/pool/$version/ward-linux-aarch64.deb" "$out/deb/pool/$version/ward_${version}_arm64.deb"
fetch rpm "$out/rpm/$version"

cd "$out/deb"
for arch in amd64 arm64; do
  mkdir -p "dists/stable/main/binary-$arch"
  apt-ftparchive --arch "$arch" packages pool > "dists/stable/main/binary-$arch/Packages"
  grep -qx "Version: $version" "dists/stable/main/binary-$arch/Packages" || { echo "no $arch package of $version" >&2; exit 1; }
  gzip -9nk "dists/stable/main/binary-$arch/Packages"
done
release=$(apt-ftparchive -o APT::FTPArchive::Release::Origin=Ward -o APT::FTPArchive::Release::Label=Ward \
  -o APT::FTPArchive::Release::Suite=stable -o APT::FTPArchive::Release::Codename=stable \
  -o APT::FTPArchive::Release::Architectures="amd64 arm64" -o APT::FTPArchive::Release::Components=main \
  release dists/stable)
printf '%s\n' "$release" > dists/stable/Release
gpg --batch --armor --detach-sign --output dists/stable/Release.gpg dists/stable/Release
gpg --batch --clearsign --output dists/stable/InRelease dists/stable/Release

cd ../rpm
createrepo_c --quiet .
gpg --batch --armor --detach-sign --output repodata/repomd.xml.asc repodata/repomd.xml
