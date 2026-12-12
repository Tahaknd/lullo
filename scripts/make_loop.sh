#!/usr/bin/env bash
# Kullanım: scripts/make_loop.sh raw_sounds/rain_light.wav SleepMixer/Resources/Sounds/rain_light.m4a
# İlk 3 saniyeyi sona crossfade'ler, böylece dosya kesintisiz döngüye girer.
set -euo pipefail
in="$1"; out="$2"; xf=3
ffmpeg -y -i "$in" -filter_complex \
  "[0]aformat=sample_rates=44100:channel_layouts=stereo,asplit[a][b];\
   [a]atrim=0:${xf},asetpts=PTS-STARTPTS[head];\
   [b]atrim=${xf},asetpts=PTS-STARTPTS[body];\
   [body][head]acrossfade=d=${xf}:c1=tri:c2=tri,loudnorm=I=-20:TP=-2,aresample=44100[out]" \
  -map "[out]" -c:a aac -b:a 128k "$out"
