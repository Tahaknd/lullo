#!/usr/bin/env bash
# Kullanım: scripts/process_freesound.sh <indirilen_klasör>
# Her <id>.mp3 dosyasından en sakin 75 saniyelik bölümü seçer, ani ses sıçramalarını raporlar,
# make_loop.sh ile kesintisiz döngüye çevirip Lullo/Resources/Sounds/<id>.m4a olarak yazar.
set -euo pipefail
src="$1"; seg=75
root="$(cd "$(dirname "$0")/.." && pwd)"
work="$(mktemp -d)"
for f in "$src"/*.mp3; do
  id="$(basename "$f" .mp3)"
  dur=$(ffprobe -v error -show_entries format=duration -of csv=p=0 "$f" | cut -d. -f1)
  # Saniye başına RMS seviyesi (dB)
  ffmpeg -v error -i "$f" -af "aformat=channel_layouts=mono,aresample=8000,asetnsamples=n=8000:p=0,astats=metadata=1:reset=1,ametadata=print:key=lavfi.astats.Overall.RMS_level:file=$work/$id.rms" -f null -
  levels=$(grep -o 'RMS_level=[-0-9.inf]*' "$work/$id.rms" | cut -d= -f2 | sed 's/-inf/-120/')
  # En düşük dalgalanmalı (max-min) pencereyi bul; ilk 5 sn'yi atla
  start=$(echo "$levels" | awk -v seg=$seg 'BEGIN{best=1e9;bs=5}{a[NR-1]=$1}END{n=NR; if(n<=seg+5){print 0; exit} for(s=5;s+seg<=n;s+=5){mx=-200;mn=200;for(i=s;i<s+seg;i++){if(a[i]>mx)mx=a[i];if(a[i]<mn)mn=a[i]} if(mx-mn<best){best=mx-mn;bs=s}} print bs}')
  spread=$(echo "$levels" | awk -v s=$start -v seg=$seg '{a[NR-1]=$1}END{mx=-200;mn=200;for(i=s;i<s+seg&&i<NR;i++){if(a[i]>mx)mx=a[i];if(a[i]<mn)mn=a[i]} printf "%.1f", mx-mn}')
  ffmpeg -v error -y -ss "$start" -t "$seg" -i "$f" "$work/$id.wav"
  "$root/scripts/make_loop.sh" "$work/$id.wav" "$root/Lullo/Resources/Sounds/$id.m4a" >/dev/null 2>&1
  printf "%-13s kaynak=%ss  bölüm=%s-%ss  dalgalanma=%sdB\n" "$id" "$dur" "$start" "$((start+seg))" "$spread"
done
rm -rf "$work"
