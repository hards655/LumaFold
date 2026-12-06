#!/usr/bin/env bash
set -euo pipefail
mkdir -p capture
adb install -r build-apk/app-debug.apk
adb shell pm clear com.lumafold.game.nativeapp
adb shell wm size 720x1280
adb shell wm density 280
adb shell input keyevent 82
adb shell screenrecord --size 720x1280 --bit-rate 10000000 --time-limit 28 /sdcard/lumafold-demo.mp4 &
record_pid=$!
sleep 1
adb shell am start -n com.lumafold.game.nativeapp/com.lumafold.game.MainActivity
sleep 4
python3 - <<'PY'
import subprocess, xml.etree.ElementTree as ET, re, time
def adb(*args):
    return subprocess.check_output(['adb',*args],text=True)
def tap_text(*labels):
    for _ in range(4):
        adb('shell','uiautomator','dump','/sdcard/lf.xml')
        root=ET.fromstring(adb('shell','cat','/sdcard/lf.xml'))
        for node in root.iter('node'):
            text=node.attrib.get('text','')
            if any(label.lower() in text.lower() for label in labels) and node.attrib.get('enabled')=='true':
                x,y,u,v=map(int,re.findall(r'\d+',node.attrib['bounds']))
                adb('shell','input','tap',str((x+u)//2),str((y+v)//2))
                return True
        time.sleep(.3)
    return False
for i in range(3):
    if not tap_text('Show move','Выполнить ход','Виконати хід','演示操作'):
        break
    time.sleep(1.0)
    if not tap_text('Next','Далее','Далі','下一关'):
        break
    time.sleep(.7)
PY
wait "$record_pid"
adb pull /sdcard/lumafold-demo.mp4 capture/LumaFold-native-demo.mp4
adb exec-out screencap -p > capture/LumaFold-native-screen.png
adb logcat -d -t 500 > capture/logcat.txt
adb shell pidof com.lumafold.game.nativeapp
