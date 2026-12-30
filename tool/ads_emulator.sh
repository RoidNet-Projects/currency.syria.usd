#!/usr/bin/env bash
set -u
APK="$1"; OUT="$2"; PKG=com.roidnet.currency.syria.usd
mkdir -p "$OUT"
adb wait-for-device
adb shell settings put global window_animation_scale 0 || true
adb shell settings put global transition_animation_scale 0 || true
adb shell settings put global animator_duration_scale 0 || true
adb install -r "$APK" | tee "$OUT/install.txt"
adb logcat -c || true
shot(){ timeout 20 adb exec-out screencap -p > "$OUT/$1.png" || true; echo "shot $1 $(date -u +%H:%M:%S)"; }
dump(){ adb shell uiautomator dump /sdcard/ui.xml >/dev/null 2>&1; adb pull /sdcard/ui.xml "$OUT/$1.xml" >/dev/null 2>&1 || true; }
tap_text(){ python3 - "$OUT/$1.xml" "$2" <<'PY'
import sys,re
try: xml=open(sys.argv[1],encoding='utf-8',errors='replace').read()
except: sys.exit(1)
for m in re.finditer(r'text="([^"]*)"[^>]*bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"',xml):
    if sys.argv[2].lower() in m.group(1).lower():
        x=(int(m.group(2))+int(m.group(4)))//2; y=(int(m.group(3))+int(m.group(5)))//2
        print(x,y); break
PY
}
echo "=== launch cold ==="
adb shell am start -n $PKG/.MainActivity
sleep 40; shot 01-after-launch; dump ui1
# Privacy dialog Accept button (fixed position on pixel_6 1080x2400;
# Flutter text is not exposed to uiautomator).
adb shell input tap 320 1360; echo "tap ANR Wait if present"; sleep 3
adb shell input tap 705 1485; echo "tap accept fixed 705 1485"
sleep 12; shot 02-home; dump ui2
adb shell input tap 348 1527; echo "tap notification Not now"; sleep 3; shot 02b-home-clear
echo "=== scroll list (native slots) ==="
for i in 1 2 3; do adb shell input swipe 540 1800 540 700 400; sleep 4; done
shot 03-scrolled
adb shell input swipe 540 700 540 1800 400; sleep 3
echo "=== tab taps ==="
# tabs are near top; tap right/center/left tab areas based on 1080 width
adb shell input tap 850 330; sleep 8; shot 04-tab2
adb shell input tap 540 330; sleep 8; shot 05-tab3
adb shell input tap 220 330; sleep 6; shot 06-tab1
echo "=== background 35s + resume (app open) ==="
adb shell input keyevent HOME; sleep 35
adb shell am start -n $PKG/.MainActivity; sleep 10; shot 07-resume
echo "=== rewarded entry search + tap ==="
dump ui3; grep -oiE 'reward|watch|video|فيديو|شاهد' "$OUT/ui3.xml" | sort | uniq -c || echo "no rewarded entry text on home"
XY=""
for t in "Watch a video" "شاهد فيديو"; do
  XY=$(tap_text ui3 "$t" || true); if [ -n "${XY:-}" ]; then echo "tap rewarded $t $XY"; adb shell input tap $XY; break; fi
done
if [ -z "${XY:-}" ]; then echo "tap rewarded fixed fallback 540 2005"; adb shell input tap 540 2005; fi
sleep 18; shot 08-rewarded
adb shell input keyevent BACK; sleep 3; shot 09-after-rewarded-back
echo "=== double back to exit ==="
adb shell input keyevent BACK; sleep 2; shot 10-back1
adb shell dumpsys window windows | grep -i mCurrentFocus || true
adb shell input keyevent BACK; sleep 3; shot 11-back2
adb shell dumpsys window windows | grep -i mCurrentFocus || true
adb logcat -d > "$OUT/logcat.txt" || true
echo "=== COUNTS loads vs shows ==="
for p in "ADS_INIT" "ADS_CONSENT" "ADS_LOAD_START format=banner" "ADS_LOADED format=banner" "ADS_FAILED format=banner" "ADS_LOAD_START format=native" "ADS_LOADED format=native" "ADS_FAILED format=native" "ADS_LOAD_START format=interstitial" "ADS_LOADED format=interstitial" "ADS_SHOWN format=interstitial" "ADS_LOAD_START format=app_open" "ADS_LOADED format=app_open" "ADS_SHOWN format=app_open" "ADS_LOAD_START format=rewarded" "ADS_LOADED format=rewarded" "ADS_SHOWN format=rewarded" "AdsService: Interstitial loaded" "AdsService: Rewarded loaded" "AdsService: AppOpen loaded" "BannerAdWidget: Loading banner" "NativeAdWidget failed" "FATAL EXCEPTION"; do
  printf '%s = %s\n' "$p" "$(grep -c "$p" "$OUT/logcat.txt" || true)"
done
grep -E "ADS_|AdsService|BannerAdWidget|NativeAdWidget|Consent|UMP" "$OUT/logcat.txt" | tail -n 80 || true
adb shell dumpsys package $PKG | grep -E "versionName|versionCode" | head -4 || true
echo "EMU_DONE"
