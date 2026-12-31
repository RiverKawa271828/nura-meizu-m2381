#!/usr/bin/env bash
# Inspect offline ext4 images only. debugfs can report a missing inode with status 0.
set -euo pipefail
image=${1:?rootfs image}
listing() {
	local output
	output=$(debugfs -R "ls -p $1" "$image" 2>/dev/null)
	[[ $output == *'/./'* ]] || { echo "Cannot inspect $1" >&2; return 1; }
	printf '%s\n' "$output"
}
for dir in /usr/lib/systemd/system /etc/systemd/system; do
	units=$(listing "$dir")
	if [[ $dir == /usr/* ]]; then
		[[ $units == *'/qbootctl.service/'* && $units == *'/meizu-wowlan@.service/'* ]] || {
			echo 'Missing qbootctl or event-driven WoWLAN unit' >&2; exit 1; }
	fi
	for sub in multi-user.target.wants graphical.target.wants sysinit.target.wants; do
		if [[ $units == *"/$sub/"* ]]; then
			links=$(listing "$dir/$sub")
			units+=$'\n'"$links"
		fi
	done
	if grep -E '/(devshell|qbootctl-meizu|meizu-noswr|meizu-retimer|meizu-touch|meizu-amps|meizu-wowlan|cell-mm-rescue)\.service/' <<<"$units" >&2; then
		echo "Retired unit in $dir" >&2
		exit 1
	fi
done
