#!/bin/sh
# Installs Ward from a repository with apt or dnf, runs it and removes it. It changes the system it runs
# on: run it as root in a throwaway container.
#
#   ./test.sh <version> <base URL, such as file:///site>
set -eu

[ $# -eq 2 ] || { echo "usage: $0 <version> <base URL>" >&2; exit 2; }
version=$1
base=$2
published=https://ward-ai-hq.github.io/linux-packages
fetch() { case "$base" in file://*) cat "${base#file://}/$1" ;; *) curl -fsSL --connect-timeout 15 --max-time 60 "$base/$1" ;; esac; }

if command -v apt-get > /dev/null; then
  mkdir -p /etc/apt/keyrings
  fetch ward.asc > /etc/apt/keyrings/ward.asc
  fetch ward.sources | sed "s|$published|$base|" > /etc/apt/sources.list.d/ward.sources
  # Only this repository, and a warning about it (such as a bad signature) is an error.
  apt-get update -o Dir::Etc::sourcelist=/etc/apt/sources.list.d/ward.sources -o Dir::Etc::sourceparts=- -o APT::Update::Error-Mode=any
  apt-get install -y ward
  remove="apt-get remove -y ward"
else
  fetch ward.repo | sed "s|$published|$base|" > /etc/yum.repos.d/ward.repo
  dnf install -y --disablerepo='*' --enablerepo=ward ward
  remove="dnf remove -y ward"
fi

out=$(ward --version)
[ "$out" = "ward $version" ] || { echo "expected ward $version, got $out" >&2; exit 1; }
$remove
[ ! -e /usr/bin/ward ] || { echo "/usr/bin/ward is left" >&2; exit 1; }
echo "test: $out installs, runs and is removed"
