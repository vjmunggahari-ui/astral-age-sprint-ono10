#!/usr/bin/env bash
# Astral Age Sprint — build video.mp4 + keyframes.jpg from the 8 generated stills.
# Stills: stills/media-generation-shot-N-*.png (AI-generated original art, 1152x2048).
# FIX-1: shot 1 replaced with a stronger opening — the traveller raises the orb
# (a captured galaxy) toward a colossal ringed planet; same purple cloak,
# gold spiral sigil and orb, so shot 8 still matches him.
# Each still becomes a ~5.6s shot with a slow zoom (zoompan, so every shot MOVES),
# joined with 0.8s crossfades, over an original synth-pad drone made with ffmpeg.
# Run from the repo root: bash build-video.sh
# Outputs: video.mp4 (39.2s, 1080x1920, H.264 + AAC), keyframes.jpg (1004x886).
set -euo pipefail

SHOTS=(
  "stills/media-generation-media-generation-shot-1-fix1-0-2d87fd8d-1b75-4124-a122-5f673ac39ec1.png"
  "stills/media-generation-shot-2-0-6379f695-2133-4128-8815-835317d3ec55.png"
  "stills/media-generation-shot-3-0-8936d684-fa9f-44d5-a2fb-e4213aee4221.png"
  "stills/media-generation-shot-4-0-a2ecd460-408c-4623-86a9-823590859df5.png"
  "stills/media-generation-shot-5-0-3efcf1f9-cce2-4dfe-b1ab-192e8ec89bd1.png"
  "stills/media-generation-shot-6-0-61cd3f1e-92b8-410c-82f9-35d689bca86f.png"
  "stills/media-generation-shot-7-0-244e3330-5b2e-458e-8b3e-c65c8706cff6.png"
  "stills/media-generation-shot-8-0-3bdfadbf-b9fb-40ad-9ac0-aeffa64b0615.png"
)

CLIP_LEN=5.6
FADE=0.8
FRAMES=168   # 5.6s at 30fps

# 1. One moving clip per still: slow zoom-in, centred.
i=1
for img in "${SHOTS[@]}"; do
  ffmpeg -v error -y -i "$img" \
    -vf "scale=1080:1920:force_original_aspect_ratio=increase,crop=1080:1920,zoompan=z='min(zoom+0.0006,1.10)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=${FRAMES}:s=1080x1920:fps=30" \
    -frames:v ${FRAMES} -c:v libx264 -pix_fmt yuv420p -r 30 "clip-${i}.mp4"
  i=$((i + 1))
done

# 2. Crossfade the 8 clips: 8 x 5.6s minus 7 x 0.8s fades = 39.2s total.
ffmpeg -v error -y \
  -i clip-1.mp4 -i clip-2.mp4 -i clip-3.mp4 -i clip-4.mp4 \
  -i clip-5.mp4 -i clip-6.mp4 -i clip-7.mp4 -i clip-8.mp4 \
  -filter_complex \
    "[0:v][1:v]xfade=transition=fade:duration=${FADE}:offset=4.8[x1]; \
     [x1][2:v]xfade=transition=fade:duration=${FADE}:offset=9.6[x2]; \
     [x2][3:v]xfade=transition=fade:duration=${FADE}:offset=14.4[x3]; \
     [x3][4:v]xfade=transition=fade:duration=${FADE}:offset=19.2[x4]; \
     [x4][5:v]xfade=transition=fade:duration=${FADE}:offset=24.0[x5]; \
     [x5][6:v]xfade=transition=fade:duration=${FADE}:offset=28.8[x6]; \
     [x6][7:v]xfade=transition=fade:duration=${FADE}:offset=33.6[x7]" \
  -map "[x7]" -c:v libx264 -pix_fmt yuv420p -r 30 video-noaudio.mp4

# 3. Original synth pad: layered sines (A2/E3/A3/C#4/E4) + slow tremolo, fade in/out.
ffmpeg -v error -y \
  -f lavfi -i "sine=frequency=110:duration=39.2" \
  -f lavfi -i "sine=frequency=164.81:duration=39.2" \
  -f lavfi -i "sine=frequency=220:duration=39.2" \
  -f lavfi -i "sine=frequency=277.18:duration=39.2" \
  -f lavfi -i "sine=frequency=329.63:duration=39.2" \
  -filter_complex "[0:a][1:a][2:a][3:a][4:a]amix=inputs=5:normalize=0,volume=0.2,tremolo=f=0.1:d=0.5,afade=t=in:st=0:d=2,afade=t=out:st=37.2:d=2[a]" \
  -map "[a]" -c:a aac -b:a 128k pad.m4a

# 4. Mux picture + pad.
ffmpeg -v error -y -i video-noaudio.mp4 -i pad.m4a \
  -map 0:v -map 1:a -c:v copy -c:a copy -shortest video.mp4

# 5. The judge's sheet — EXACT commands from the competition requirements.
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 video.mp4)
for i in 0 1 2 3 4 5 6 7; do T=$(awk -v i=$i -v d="$D" 'BEGIN { printf "%.3f", (i + 0.5) * d / 8 }'); ffmpeg -v error -y -ss "$T" -i video.mp4 -frames:v 1 -vf "scale=248:441:force_original_aspect_ratio=decrease,pad=248:441:(ow-iw)/2:(oh-ih)/2:black" still-$i.png; done
ffmpeg -v error -y -i still-%d.png -vf "tile=4x2:padding=4:color=black" -frames:v 1 -q:v 3 keyframes.jpg

# 6. Clean intermediates (stills stay in stills/, still-*.png stay OUT of the repo).
rm -f clip-1.mp4 clip-2.mp4 clip-3.mp4 clip-4.mp4 clip-5.mp4 clip-6.mp4 clip-7.mp4 clip-8.mp4 video-noaudio.mp4 pad.m4a still-0.png still-1.png still-2.png still-3.png still-4.png still-5.png still-6.png still-7.png

echo "Built: video.mp4 + keyframes.jpg"
ffprobe -v error -show_entries format=duration,size -show_entries stream=codec_type,codec_name,width,height -of default=noprint_wrappers=1 video.mp4
