#!/bin/sh
# Exercise only the calibration helpers, with no real mixer or session bus.
set -eu
script=${PIN_PMAPORTS:?}/device/downstream/device-meizu-meizu20/meizu-audio-route.sh
sh -n "$script"
pkg=${script%/*}
grep -Fq 'KERNEL=="controlC[0-9]*", ATTRS{id}=="MEIZU20"' "$pkg/80-meizu20-audio.rules"
grep -Fq 'ENV{SYSTEMD_WANTS}+="meizu-audio-route.service"' "$pkg/80-meizu20-audio.rules"
if grep -Eq 'while .*asound|sleep 3$' "$script" ||
   grep -q '^WantedBy=' "$pkg/meizu-audio-route.service" ||
   grep -q '^enable meizu-audio-route.service' "$pkg"/80-*.preset; then exit 1; fi
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
# UCM must prime both caches and select the protected path before routing.
cat >"$work/expected" <<'EOF'
SPK DSP Set CAL_AMBIENT=30
SPK DSP Set CAL_R=9599
SPK DSP Set CAL_STATUS=1
SPK DSP Set CAL_CHECKSUM=9600
RCV DSP Set CAL_AMBIENT=30
RCV DSP Set CAL_R=8626
RCV DSP Set CAL_STATUS=1
RCV DSP Set CAL_CHECKSUM=8627
SPK DACPCM Source=DSP_TX1
RCV DACPCM Source=DSP_TX1
EOF
sed -n '/^SectionVerb {/,/^}/p' "${script%/*}/HiFi.conf" |
	awk -F"'" '/cset / { sub(/^ /, "", $3); sub(/"$/, "", $3); print $2 "=" $3 }' |
	head -n 10 >"$work/actual"
diff -u "$work/expected" "$work/actual"
if grep -Eq '(^|[[:space:]])cset[[:space:]]|drivers_probe|/bind' "$script"; then exit 1; fi
sed -n '/^dsp_is()/,/^}/p; /^voice_idle()/,/^}/p; /^play_silence()/,/^}/p; /^verify_amp()/,/^}/p; /^powered_verify()/,/^}/p' "$script" |
	sed -e 's/\[ -S "\$XDG_RUNTIME_DIR\/pulse\/native" \]/[ "$session" = up ]/' -e "s|/sys/bus/aprbus/devices/\*/voice_route|$work/voice_route|" >"$work/helpers"
. "$work/helpers"
CARD=MEIZU20
echo off >"$work/voice_route"
amixer() {
	[ "$2" = MEIZU20 ] && [ "$3" = cget ] || return 1
	echo '  ; type=BYTES,access=r--v----,values=4'
	[ -f "$work/powered" ] || return 1
	case "$4" in
		*CSPL_STATE) echo '  : values=0x00,0x00,0x00,0x00' ;;
		*SPK*CAL_R_SELECTED) echo '  : values=0x00,0x00,0x25,0x7f' ;;
		*RCV*CAL_R_SELECTED) echo "  : values=$rcv" ;;
		*"DACPCM Source") echo "  : values=$mux" ;;
	esac
}
su() {
	[ "$3" = user ] && [ "$4" = -c ] || return 1
	# Run the actual pulse pipeline with a fake session and output sink.
	id() { echo 2345; }
	timeout() {
		[ "$XDG_RUNTIME_DIR" = /run/user/2345 ] || return 1
		[ "$PULSE_SERVER" = unix:/run/user/2345/pulse/native ] || return 1
		if [ "$1" = 3 ]; then
			[ "$*" = "3 pactl get-sink-mute alsa_output.platform-sound.HiFi__Speaker__sink" ] &&
				[ "$sink_ready" = yes ]
			return
		fi
		[ "$sink_ready" = yes ] || touch "$work/early-playback"
		[ "$*" = "8 pacat --playback --format=s16le --rate=48000 --channels=2 --device=alsa_output.platform-sound.HiFi__Speaker__sink" ] || return 1
		[ "$(wc -c)" -eq 576000 ] || return 1
		[ "$session" = up ] || return 1
		touch "$work/powered"
		sleep 2
		rm -f "$work/powered"
	}
	eval "$5"
}
rcv=0x00,0x00,0x21,0xb2
mux=3
session=up
sink_ready=no
if powered_verify; then exit 1; else [ "$?" = 2 ]; fi
[ ! -e "$work/early-playback" ]
sink_ready=yes
powered_verify
[ ! -e "$work/powered" ]
touch "$work/powered"
rcv=0x00,0x00,0x20,0xc8
if verify_amp RCV 0x00,0x00,0x21,0xb2; then exit 1; fi
mux=1
if verify_amp SPK 0x00,0x00,0x25,0x7f; then exit 1; fi
rm "$work/powered"
session=down
if powered_verify; then exit 1; else [ "$?" = 2 ]; fi
echo speaker >"$work/voice_route"
session=up
if powered_verify; then exit 1; else [ "$?" = 2 ]; fi
echo 'Meizu audio route checks passed'
