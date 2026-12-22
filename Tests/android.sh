#!/bin/sh
# Executar com o APK de teste instalado em um dispositivo dedicado.
set -eu
command -v adb >/dev/null || { echo 'ADB ausente. Instale Android SDK Platform-Tools.' >&2; exit 2; }
: "${1:?Informe o serial do adb devices}"
: "${2:?Informe o pacote instalado}"
case "$2" in *[!a-zA-Z0-9._]*) exit 2;; esac
device() { adb -s "$serial" "$@"; }
pkg=$2
serial=$1
[ "$(device get-state)" = device ]
mkdir -p Saved/QA
out=$(mktemp -d Saved/QA/run-XXXXXX)
device shell getprop ro.product.model > "$out/model.txt"
device shell getprop ro.build.version.sdk > "$out/api.txt"
device shell getprop ro.product.cpu.abilist > "$out/abi.txt"
activity=$(device shell cmd package resolve-activity --brief "$pkg" | tr -d '\r' | tail -1)
case "$activity" in "$pkg"/*) ;; *) echo "Activity indisponível"; exit 1;; esac
device shell am start -W -n "$activity" > "$out/start.txt"
grep -q 'Status: ok' "$out/start.txt"
snapshot() {
    pid=$(device shell pidof -s "$pkg" | tr -d '\r')
    [ -n "$pid" ] || { echo 'Processo ausente'; exit 1; }
    device exec-out screencap -p > "$out/$1.png"
    device shell dumpsys meminfo "$pkg" > "$out/$1-memory.txt"
    device shell dumpsys thermalservice > "$out/$1-thermal.txt"
    device shell dumpsys gfxinfo "$pkg" framestats > "$out/$1-frames.txt"
    device logcat -d --pid="$pid" > "$out/$1-log.txt"
}
echo 'No abrigo, pressione Enter.'
read -r answer
snapshot abrigo
echo 'Jogue até o Sineiro, teste movimento e ataque simultâneos e pressione Enter.'
read -r answer
snapshot sineiro
echo "Evidências em $out. Revisão manual pendente."
