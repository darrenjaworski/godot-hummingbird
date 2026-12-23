#!/usr/bin/env bash
# Download, preview and prepare sound effects. Needs ffmpeg. Never overwrites.
#
#   tools/sound.sh fetch URL NAME      save a generated sound to assets/raw/sfx/NAME.mp3
#   tools/sound.sh play NAME...        play raw sounds in order (macOS)
#   tools/sound.sh use NAME OUT [SKIP] trim, level and save as assets/sfx/OUT.wav, cutting SKIP seconds off a slow start
#   tools/sound.sh loop NAME OUT       level only, save as assets/sfx/OUT.wav (keeps the loop intact)
set -euo pipefail
cd "$(dirname "$0")/.."
raw=assets/raw/sfx
out=assets/sfx
peak=-3 # dBFS; balance sounds against each other in Godot, not here

usage() { sed -n '4,7s/^# *//p' "$0"; exit 1; }
new_file() { [ ! -e "$1" ] || { echo "$1 exists; use another name" >&2; exit 1; }; }
source_file() { [ -f "$raw/$1.mp3" ] || { echo "no $raw/$1.mp3" >&2; exit 1; }; echo "$raw/$1.mp3"; }
gain() {
	ffmpeg -hide_banner -nostdin -i "$1" -af volumedetect -f null - 2>&1 |
		awk -v peak="$peak" '/max_volume/ { printf "%.1f", peak - $(NF-1) }'
}
report() {
	echo "$1: $(ffprobe -v error -show_entries format=duration -of csv=p=0 "$1")s, peak $peak dBFS"
}

[ $# -ge 2 ] || usage
command=$1; shift
case $command in
fetch)
	[ $# -eq 2 ] || usage
	mkdir -p "$raw"; new_file "$raw/$2.mp3"
	curl --fail --silent --show-error --location --proto '=https' -o "$raw/$2.mp3" "$1"
	ffprobe -v error "$raw/$2.mp3" || { rm "$raw/$2.mp3"; echo "not a sound file" >&2; exit 1; }
	echo "$raw/$2.mp3"
	;;
play)
	for name in "$@"; do
		file=$(source_file "$name"); echo "$name"; afplay "$file"; sleep 0.6
	done
	;;
use)
	[ $# -eq 2 ] || [ $# -eq 3 ] || usage
	file=$(source_file "$1"); mkdir -p "$out"; new_file "$out/$2.wav"
	# Trim quiet at both ends; the reversed fade-in is a 10 ms fade-out.
	trim="silenceremove=start_periods=1:start_threshold=-45dB"
	ffmpeg -v error -nostdin -i "$file" -ac 1 -ar 44100 \
		-af "volume=$(gain "$file")dB,$trim,areverse,$trim,afade=d=0.01,areverse,atrim=start=${3:-0},asetpts=PTS-STARTPTS,afade=d=0.005" "$out/$2.wav"
	report "$out/$2.wav"
	;;
loop)
	[ $# -eq 2 ] || usage
	file=$(source_file "$1"); mkdir -p "$out"; new_file "$out/$2.wav"
	ffmpeg -v error -nostdin -i "$file" -vn -ar 44100 -af "volume=$(gain "$file")dB" "$out/$2.wav"
	report "$out/$2.wav"
	;;
*) usage ;;
esac
