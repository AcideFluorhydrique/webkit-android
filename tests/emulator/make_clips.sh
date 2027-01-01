#!/bin/bash
# SPDX-License-Identifier: LGPL-2.1-or-later
# Makes the clips for media.html: files with sound, and fragmented tracks for Media Source Extensions.
set -euo pipefail
cd "$1"
ff() { ffmpeg -hide_banner -loglevel error -y "$@"; }
picture=(-f lavfi -i testsrc2=size=640x360:rate=25:duration=20)
sound=(-f lavfi -i sine=frequency=440:duration=20)
fragments=(-movflags frag_keyframe+empty_moov+default_base_moof)
common=(-pix_fmt yuv420p -g 50)

ff "${sound[@]}" -c:a aac "${fragments[@]}" aac-audio.mp4
ff "${picture[@]}" "${common[@]}" -c:v libx264 -profile:v high -level 3 "${fragments[@]}" h264-video.mp4 &
ff "${picture[@]}" "${common[@]}" -c:v libx265 -preset fast -x265-params log-level=error -tag:v hev1 "${fragments[@]}" hevc-video.mp4 &
ff "${picture[@]}" "${common[@]}" -c:v libsvtav1 -preset 10 "${fragments[@]}" av1-video.mp4 &
ff "${picture[@]}" "${common[@]}" -c:v libvpx-vp9 -deadline realtime -cpu-used 8 vp9-video.webm &
wait
for codec in h264 hevc av1; do
    ff -i $codec-video.mp4 -i aac-audio.mp4 -c copy -movflags +faststart $codec.mp4
done
ff -i vp9-video.webm "${sound[@]}" -c:v copy -c:a libopus vp9.webm
# Sound only, so that a clip that plays has been decoded.
ff "${sound[@]}" -c:a ac3 ac3.mp4
ff "${sound[@]}" -ar 48000 -ac 2 -c:a dca -strict -2 dts.mp4
ls -l
