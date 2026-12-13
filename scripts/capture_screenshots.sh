#!/bin/zsh
# Captures raw App Store screenshots for one or more languages on iPhone 6.9" and iPad 13".
# Requires a DEBUG build installed on both simulators (ScreenshotScene launch arguments).
#
#   scripts/capture_screenshots.sh de fr ja      # selected languages
#   scripts/capture_screenshots.sh               # all languages
#
# Output: Design/screenshots/raw/<lang>/{iphone,ipad}/{mixer,timer,mixes,sounds}.png
set -euo pipefail

ROOT=${0:A:h:h}
BUNDLE=com.tahaknd.lullo
IPHONE=${IPHONE_UDID:-4B3D9BF4-9327-42E4-A353-544568F0B098}   # iPhone 16 Pro Max → 1320x2868
IPAD=${IPAD_UDID:-D6200B96-8FF5-484F-B32E-C2C19AA71093}       # iPad Pro 13-inch (M4) → 2064x2752
ALL=(en tr es pt-BR de fr ja ko zh-Hans ar it nl ru zh-Hant pl sv id th)
LANGS=(${@:-$ALL})
SCENES=(mixer timer mixes sounds)

locale_for() {
  case $1 in
    en) echo en_US;; pt-BR) echo pt_BR;; zh-Hans) echo zh_CN;; zh-Hant) echo zh_TW;;
    *) echo "${1}_$(echo $1 | tr a-z A-Z)";;
  esac
}

prepare() {  # $1 device, $2 lang — system language drives the status bar date
  local dev=$1 lang=$2
  xcrun simctl boot $dev 2>/dev/null || true
  xcrun simctl spawn $dev defaults write "Apple Global Domain" AppleLanguages -array $lang
  xcrun simctl spawn $dev defaults write "Apple Global Domain" AppleLocale $(locale_for $lang)
  xcrun simctl shutdown $dev
  xcrun simctl boot $dev
  xcrun simctl bootstatus $dev >/dev/null
  xcrun simctl status_bar $dev override --time "9:41" --batteryState charged --batteryLevel 100 \
    --wifiBars 3 --cellularBars 4 --dataNetwork wifi 2>/dev/null || true
}

for lang in $LANGS; do
  for pair in "iphone:$IPHONE" "ipad:$IPAD"; do
    kind=${pair%%:*}; dev=${pair#*:}
    out=$ROOT/Design/screenshots/raw/$lang/$kind
    mkdir -p $out
    prepare $dev $lang
    for scene in $SCENES; do
      xcrun simctl terminate $dev $BUNDLE 2>/dev/null || true
      xcrun simctl launch $dev $BUNDLE -LulloScreenshots YES -LulloScene $scene \
        -AppleLanguages "($lang)" -AppleLocale $(locale_for $lang) >/dev/null
      sleep 5
      xcrun simctl io $dev screenshot $out/$scene.png >/dev/null 2>&1
    done
    xcrun simctl terminate $dev $BUNDLE 2>/dev/null || true
    echo "captured $lang/$kind"
  done
done
