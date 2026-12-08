#!/bin/sh
set -eu

if [ "$#" -ne 1 ]; then
	echo "Usage: $0 /path/to/photonicat_openwrt" >&2
	exit 2
fi

repo=$1
expected=4d96cd108e235682e4d9574a9449abc098f42438
actual=$(git -C "$repo" rev-parse HEAD 2>/dev/null) || {
	echo "Not a Git checkout: $repo" >&2
	exit 1
}

if [ "$actual" != "$expected" ]; then
	echo "Expected Photonicat source commit $expected; found $actual" >&2
	exit 1
fi

src=$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)

copy_patch() {
	source_file=$1
	target_file=$2
	mkdir -p "$(dirname -- "$target_file")"

	if [ -e "$target_file" ]; then
		if cmp -s "$source_file" "$target_file"; then
			echo "Already present: $target_file"
			return
		fi
		echo "Refusing to overwrite a different file: $target_file" >&2
		exit 1
	fi

	cp "$source_file" "$target_file"
	echo "Installed: $target_file"
}

for patch in "$src"/patches/ath12k/*.patch; do
	copy_patch "$patch" "$repo/package/kernel/mac80211/patches/ath12k/$(basename "$patch")"
done

for patch in "$src"/patches/subsys/*.patch; do
	copy_patch "$patch" "$repo/package/kernel/mac80211/patches/subsys/$(basename "$patch")"
done
