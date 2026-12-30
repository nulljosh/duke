#!/bin/bash
# Streams the headless player to Twitch without OBS: reads run.sh's feed on udp://127.0.0.1:9000 (so close any OBS
# Media Source on it first). Run: bash run.sh, then bash stream.sh. Stop with Ctrl-C.
# The picture is 4x the GBA's pixels inside 720p. The player makes no sound, so the audio track is silent.
# Uses the same key file as ../pikmin/stream.sh, so stream one game at a time. The key is redacted from the log.
cd "$(dirname "$0")"
KEY=$(cat /Volumes/LaCie/dolphin-duke/twitch.key) || exit 1
ffmpeg -hide_banner -loglevel warning -stats_period 30 \
  -i "udp://127.0.0.1:9000?overrun_nonfatal=1&fifo_size=1000000" \
  -f lavfi -i anullsrc=r=48000:cl=stereo \
  -vf "scale=240:160:flags=neighbor,scale=960:640:flags=neighbor,pad=1280:720:160:40,format=yuv420p" \
  -map 0:v -map 1:a -r 30 -c:v h264_videotoolbox -b:v 3000k -maxrate 3000k -bufsize 6000k -g 60 \
  -c:a aac -b:a 128k -shortest -f flv "rtmp://live.twitch.tv/app/$KEY" 2>&1 | sed -u "s/$KEY/<key>/g" > stream.log
