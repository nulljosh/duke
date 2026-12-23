#!/bin/bash
# Sends run.sh's local feed to Twitch, without OBS. Start run.sh first, then `bash stream.sh`; Ctrl-C ends the stream.
# It is a separate process, so a dropped connection never stalls the player. It stops 10 s after the feed does.
# The player has no sound yet, so a silent track goes with the picture.
# The key lives only in ~/.config/duke/twitch.key (mode 600), or the file TWITCH_KEY_FILE names, and is redacted from the log.
cd "$(dirname "$0")" || exit 1
KEY_FILE="${TWITCH_KEY_FILE:-$HOME/.config/duke/twitch.key}"
[ -s "$KEY_FILE" ] || { echo "No Twitch key in $KEY_FILE" >&2; exit 1; }
KEY=$(cat "$KEY_FILE")
ffmpeg -nostdin -hide_banner -loglevel warning \
  -i "udp://127.0.0.1:9000?timeout=10000000&fifo_size=100000&overrun_nonfatal=1" \
  -f lavfi -i anullsrc=r=48000:cl=stereo \
  -map 0:v -map 1:a -shortest -vf format=yuv420p \
  -c:v libx264 -preset veryfast -b:v 2500k -maxrate 2500k -bufsize 5000k -r 60 -g 120 \
  -c:a aac -b:a 128k -f flv "rtmp://live.twitch.tv/app/$KEY" 2>&1 | sed -u "s/$KEY/<key>/g" > stream.log
