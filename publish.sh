#!/bin/sh
# Builds, signs and tests the repositories of one Ward release, then deploys them to Cloudflare.
# Needs Docker, Node, a wrangler login, and the private key in the file that WARD_SIGNING_KEY names.
#
#   ./publish.sh <version> [--no-deploy]
set -eu

[ $# -ge 1 ] || { echo "usage: $0 <version> [--no-deploy]" >&2; exit 2; }
version=$1
key=${WARD_SIGNING_KEY:-$HOME/.config/ward-ai/linux-packages-signing-key.asc}
[ -r "$key" ] || { echo "no signing key at $key" >&2; exit 1; }
cd "$(dirname "$0")"

# macOS has no timeout command.
limit() { perl -e 'alarm shift; exec @ARGV or die "$ARGV[0]: $!\n"' "$@"; }

limit 300 docker build -q -t ward-linux-packages - << 'DOCKERFILE'
FROM debian:13-slim
RUN apt-get update -qq && apt-get install -y -qq apt-utils createrepo-c curl ca-certificates gnupg
DOCKERFILE
rm -rf site
docker run --rm -v "$PWD:/repo" -v "$key:/key:ro" ward-linux-packages \
  timeout 240 sh -c 'GPG_PRIVATE_KEY="$(cat /key)" /repo/build.sh "$1" /repo/site' sh "$version"

pids=
for image in debian:13-slim ubuntu:22.04 fedora:43 rockylinux:9; do
  docker run --rm -v "$PWD/test.sh:/test.sh:ro" -v "$PWD/site:/site:ro" "$image" \
    timeout 180 sh /test.sh "$version" file:///site > /dev/null 2>&1 &
  pids="$pids $!:$image"
done
failed=0
for entry in $pids; do
  if wait "${entry%%:*}"; then echo "${entry#*:}: ok"; else echo "${entry#*:}: FAILED" >&2; failed=1; fi
done
[ "$failed" = 0 ] || exit 1

[ "${2:-}" != --no-deploy ] || exit 0
limit 600 npx --yes wrangler@4.177.0 deploy
