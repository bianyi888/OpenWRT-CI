#!/bin/bash
# SPDX-License-Identifier: MIT

set -euo pipefail

DEST=${1:?Usage: build-homelab.sh /path/to/package/homelab-os}
REV=a33e4a7601d4b1364ff8ce66fa7612aa42abc7fd
HASH=6c497f3519d915e89a28e909fd4dbe87df4ef2e80cb4e12bd4ff3575574a498b
TMP=$(mktemp -d)
trap 'rm -rf -- "$TMP"' EXIT

curl --fail --silent --show-error --location --retry 3 --proto '=https' \
	"https://codeload.github.com/imetn/homelab-os/tar.gz/$REV" -o "$TMP/source.tar.gz"
printf '%s  %s\n' "$HASH" "$TMP/source.tar.gz" | sha256sum -c -
mkdir "$TMP/source"
tar -xzf "$TMP/source.tar.gz" -C "$TMP/source" --strip-components=1
cd "$TMP/source"

mkdir -p "$TMP/payload"
npx --yes pnpm@11.25.0 install --frozen-lockfile --ignore-scripts
npx --yes pnpm@11.25.0 build
(
	cd agent
	CGO_ENABLED=0 GOOS=linux GOARCH=arm64 GOTOOLCHAIN=go1.26.12 \
		go build -trimpath -ldflags='-s -w' -o "$TMP/payload/homelab-agent" .
)
readelf -h "$TMP/payload/homelab-agent" | grep 'Machine:.*AArch64'
test -s dist/index.html
cp -a dist "$TMP/payload/"
cp agent/site.example.json LICENSE "$TMP/payload/"

sed -e '/^start_service() {/a\  /usr/libexec/homelab-os-ready agent || return 0' \
	-e 's#-static /mnt/nvme-docker/apps/hl-home/dist#-static /usr/share/homelab-os/www#' \
	deploy/homelab-agent.init > "$TMP/payload/homelab-agent.init"
sed -e '/^start_service() {/a\  /usr/libexec/homelab-os-ready guardian || return 0' \
	-e 's#procd_set_param env GOMAXPROCS#procd_set_param env HOMELAB_DATA_DIR=/mnt/nvme-docker/apps/hl-home GOMAXPROCS#' \
	deploy/homelab-guardian.init > "$TMP/payload/homelab-guardian.init"
sh -n "$TMP/payload/homelab-agent.init"
sh -n "$TMP/payload/homelab-guardian.init"
grep -q 'homelab-os-ready agent' "$TMP/payload/homelab-agent.init"
grep -q 'homelab-os-ready guardian' "$TMP/payload/homelab-guardian.init"

test -f "$DEST/Makefile"
test ! -e "$DEST/payload"
mv "$TMP/payload" "$DEST/payload"
