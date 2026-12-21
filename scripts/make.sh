#!/usr/bin/env bash
set -euo pipefail
W=$(ffprobe -v error -select_streams v:0 -show_entries stream=width -of csv=p=0 clip.mp4 | head -1 | tr -dc '0-9')
H=$(ffprobe -v error -select_streams v:0 -show_entries stream=height -of csv=p=0 clip.mp4 | head -1 | tr -dc '0-9')
D=$(ffprobe -v error -show_entries format=duration -of csv=p=0 clip.mp4 | head -1)
echo "dims ${W} x ${H}, duration ${D}"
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

# ---- voice: piper TTS, espeak-ng fallback ----
LINE1="And now, a special message from the Secretary of Health and Human Services, during Fleshoidweek."
LINE2="Protein builds doorways. Open your mind."
if [ -x ./piper/piper ] && [ -f ryan.onnx ]; then
  echo "$LINE1" | ./piper/piper --model ryan.onnx --config ryan.onnx.json --output_file v1.wav --length_scale 0.95 --sentence_silence 0.15 2>/dev/null
  echo "$LINE2" | ./piper/piper --model ryan.onnx --config ryan.onnx.json --output_file v2.wav --length_scale 1.0 2>/dev/null
else
  echo "WARN piper unavailable - espeak-ng fallback"
  espeak-ng -s 135 -p 30 -v en-us -w v1.wav "$LINE1"
  espeak-ng -s 125 -p 30 -v en-us -w v2.wav "$LINE2"
fi
printf "file 'v1.wav'\nfile 'v2.wav'\n" > vlist.txt
ffmpeg -y -hide_banner -loglevel error -f concat -safe 0 -i vlist.txt -ar 48000 -ac 2 -c:a pcm_s16le voice.wav
VD=$(ffprobe -v error -show_entries format=duration -of csv=p=0 voice.wav | head -1)
TEMPO=$(python3 -c "print(round(max(1.0, float('$VD')/(float('$D')-0.55)),4))")
T2=$(python3 -c "print(round(1.0638*$TEMPO,4))")
echo "voice duration ${VD}s, tempo ${TEMPO} (chain ${T2})"
echo "--- voice levels ---"
ffmpeg -hide_banner -i voice.wav -af volumedetect -f null - 2>&1 | grep -E "mean_volume|max_volume" || true

# ---- press-room bed + voice mix ----
FADE=$(python3 -c "print(round(max(0.0, float('$D')-0.7),2))")
ffmpeg -y -hide_banner -loglevel error -i voice.wav \
  -f lavfi -t "$D" -i "anoisesrc=color=brown:amplitude=0.6:r=48000:seed=7" \
  -f lavfi -t "$D" -i "sine=frequency=62:r=48000" \
  -f lavfi -t "$D" -i "anoisesrc=color=pink:amplitude=0.3:r=48000:seed=11" \
  -filter_complex "[0:a]asetrate=48000*0.94,aresample=48000,atempo=${T2},adelay=220|220,apad,atrim=0:${D}[v];[1:a]lowpass=f=520,highpass=f=80,volume=0.45,tremolo=f=0.4:d=0.3[bed];[2:a]volume=0.10[hum];[3:a]highpass=f=1500,lowpass=f=6500,tremolo=f=6:d=0.95,volume=0.30[clat];[v][bed][hum][clat]amix=inputs=4:normalize=0:duration=first,alimiter=limit=0.9,afade=t=out:st=${FADE}:d=0.7[a]" \
  -map "[a]" -c:a pcm_s16le mix.wav
echo "--- mix levels ---"
ffmpeg -hide_banner -i mix.wav -af volumedetect -f null - 2>&1 | grep -E "mean_volume|max_volume" || true

# ---- picture + sound ----
ffmpeg -y -hide_banner -loglevel warning -i clip.mp4 -i mix.wav -vf "drawbox=x=0:y=${BY}:w=iw:h=${BH}:color=0x04121C:t=fill,drawbox=x=0:y=${BY}:w=iw:h=2:color=0x4A545C:t=fill,drawtext=fontfile=${FONT}:textfile=ticker.txt:fontsize=${FS}:fontcolor=0xF0F2F0:x='${X0}-t*${SP}':y=${Y}" -map 0:v -map 1:a -c:v libx264 -crf 20 -preset medium -pix_fmt yuv420p -c:a aac -b:a 160k -shortest -movflags +faststart out/fleshoid_ticker.mp4
ffmpeg -y -hide_banner -loglevel error -i out/fleshoid_ticker.mp4 -vn -c:a libmp3lame -b:a 128k out/soundtrack.mp3 || true
ffmpeg -y -hide_banner -loglevel error -ss 1.2 -i out/fleshoid_ticker.mp4 -frames:v 1 -q:v 3 out/poster.jpg || true
ffprobe -v error -show_entries format=duration:stream=codec_type,codec_name -of default=nw=1 out/fleshoid_ticker.mp4
ls -la out *.wav
