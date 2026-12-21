#!/usr/bin/env bash
set -euo pipefail
W=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 clip.mp4 | head -1 | tr -dc '0-9')
H=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 clip.mp4 | head -1 | tr -dc '0-9')
echo "dims $W x $H"
PHRASE="FLESHOID DAY DECLARED NATIONAL HOLIDAY /// REPORT ANY NEW EYES TO YOUR LOCAL HIEROPHANT IMMEDIATELY /// AMERICA'S NEXT TOP FLESHOID PREMIERES TONIGHT /// "
printf '%s' "$PHRASE$PHRASE$PHRASE$PHRASE$PHRASE$PHRASE" > ticker.txt
FS=$(python3 -c "print(round($H*0.036))")
Y=$(python3 -c "print(round($H*0.914))")
BH=$(python3 -c "print(round($H*0.107))")
BY=$(python3 -c "print(round($H*0.893))")
SP=$(python3 -c "print(round($W*0.13,2))")
X0=$(python3 -c "print(-round($W*1.2))")
echo "fontsize=$FS y=$Y bandy=$BY bandh=$BH speed=$SP x0=$X0"
mkdir -p out
FONT=/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf
ffmpeg -y -hide_banner -loglevel warning -i clip.mp4 -vf "drawbox=x=0:y=${BY}:w=iw:h=${BH}:color=0x04121C:t=fill,drawbox=x=0:y=${BY}:w=iw:h=2:color=0x4A545C:t=fill,drawtext=fontfile=${FONT}:textfile=ticker.txt:fontsize=${FS}:fontcolor=0xF0F2F0:x='${X0}-t*${SP}':y=${Y}" -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -movflags +faststart -an out/fleshoid_ticker.mp4
ls -la out
