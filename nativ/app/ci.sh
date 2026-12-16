#!/usr/bin/env bash
# Bau-Schritte der nativen OwnView-App auf einem Mac (Codemagic, Workflow „nativ-pruefen“ in codemagic.yaml, ruft diese Datei auf).
# Übernommen aus Cutr (`_referenz/cutr/app/ci.sh`) und angepasst.
#
#   nativ/app/ci.sh projekt        Xcode-Projekt aus nativ/app/project.yml erzeugen (XcodeGen, lädt es bei Bedarf herunter)
#   nativ/app/ci.sh bauen          App für den Simulator bauen
#   nativ/app/ci.sh bauen-tests    App und Tests für den Simulator bauen
#   nativ/app/ci.sh bilder         Prüfungen (OwnViewTests) und Bilder-Test → nativ/_lauf/bilder/<name>__<groesse>.png
#   nativ/app/ci.sh start          App im Simulator starten; grün nur, wenn binnen 30 s „OWNVIEW_NATIV_START ok“ im Log steht
#   nativ/app/ci.sh video          Vorführung (nativ/app/OwnViewVorfuehrung) bedient die App, der Bildschirm wird aufgenommen
#                                  → nativ/_lauf/video/ablauf.mp4 (höchstens 30 s); fehlende Elemente in nativ/_lauf/video/fehlt.txt;
#                                  danach echte Bildschirm-Fotos nativ/_lauf/video/echt_*.png
# „start“ und „video“ stellen den Simulator auf Hell (Hauptmodus der App).
#
# Logs, Bilder und Video liegen unter nativ/_lauf/. Scheitert ein Bau oder Test, stehen alle Fehler-Zeilen in
# nativ/_lauf/logs/fehler.txt (damit ein Lauf alle Fehler zeigt, nicht nur den ersten).
# Jeder Schritt hängt seine Dauer an nativ/_lauf/logs/zeit.txt an („<Schritt> <Sekunden>“).
set -euo pipefail
cd "$(dirname "$0")/../.."

XCODEGEN_VERSION=2.49.0
LAUF="$PWD/nativ/_lauf"
ABGELEITET="$PWD/nativ/build/dd"
PROJEKT=nativ/app/OwnView.xcodeproj
SCHEMA=OwnView
BUNDLE_ID=at.desteny.ownview
mkdir -p "$LAUF/logs" "$LAUF/bilder" "$LAUF/video"

SCHRITT="${1:-}"
SCHRITT_START=$SECONDS
zeit_tabelle() {
  local ende=$?
  if [ -n "$SCHRITT" ]; then
    local zusatz=""
    if [ "$ende" -ne 0 ]; then zusatz=" (Ende-Code $ende)"; fi
    echo "$SCHRITT $((SECONDS - SCHRITT_START))$zusatz" >> "$LAUF/logs/zeit.txt"
    if [ "$SCHRITT" = video ] || [ "$ende" -ne 0 ]; then
      echo "===== Zeit je Schritt (Sekunden, nativ/_lauf/logs/zeit.txt) ====="
      cat "$LAUF/logs/zeit.txt"
    fi
  fi
}
trap zeit_tabelle EXIT

# Simulator: zuerst das iPhone 18 Pro Max (größte der drei Bild-Größen), sonst ein anderes Pro Max, sonst irgendein iPhone.
# Nur Laufzeiten, die das gewählte Xcode kennt (iOS-Version <= Simulator-SDK), davon die neueste.
simulator() {
  local re='[0-9A-F]{8}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{4}-[0-9A-F]{12}' sdk liste muster version zeile kandidaten wahl
  sdk=$(xcrun --sdk iphonesimulator --show-sdk-version)
  liste=$(xcrun simctl list devices available | awk '/^-- iOS [0-9.]+ --/ { v=$3; next } /^-- / { v=""; next } v != "" { print v, $0 }')
  for muster in 'iPhone 18 Pro Max \(' 'iPhone 1[0-9] Pro Max \(' 'iPhone'; do
    kandidaten=""
    while read -r version zeile; do
      [ -n "$version" ] || continue
      echo "$zeile" | grep -qE "$muster" || continue
      [ "$(printf '%s %s' "$version" "$sdk" | tr ' ' '\n' | sort -V | tail -n 1)" = "$sdk" ] || continue
      kandidaten="$kandidaten$version $(echo "$zeile" | grep -oE "$re" | head -n 1)"$'\n'
    done <<< "$liste"
    wahl=$(printf '%s' "$kandidaten" | grep -v '^$' | sort -V | tail -n 1 || true)
    if [ -n "$wahl" ]; then break; fi
  done
  if [ -z "$wahl" ]; then echo "FEHLER: kein passender iPhone-Simulator (SDK $sdk)" >&2; xcrun simctl list devices available >&2; exit 1; fi
  echo "Simulator iOS $wahl: $(xcrun simctl list devices available | grep "${wahl#* }" | sed 's/^ *//')" >&2
  echo "${wahl#* }"
}

START_ZEIT=$SECONDS
zeit() { echo "ZEIT $1 $((SECONDS - START_ZEIT)) s"; }

simulator_bereit() { # $1 = UDID
  xcrun simctl boot "$1" 2>/dev/null || true
  xcrun simctl bootstatus "$1" -b
}

# Alle Fehler-Zeilen eines Logs nach nativ/_lauf/logs/fehler.txt (angehängt, je Log mit Überschrift).
fehler_sammeln() { # $1 = Name des Logs
  local log="$LAUF/logs/$1.log"
  {
    echo "===== $1.log ====="
    grep -E '(error:|: error|fatal error|failed \(|XCTAssert|\*\* (BUILD|TEST|TEST BUILD) FAILED|Testing failed|The following build commands failed)' "$log" \
      | sort -u || echo "(keine Zeile mit „error“ gefunden; letzte Zeilen im Log $1.log)"
  } >> "$LAUF/logs/fehler.txt"
  echo "===== Fehler-Zeilen (nativ/_lauf/logs/fehler.txt) ====="
  cat "$LAUF/logs/fehler.txt"
}

xcodebuild_log() { # $1 = Name des Logs, Rest = Argumente für xcodebuild
  local name=$1; shift
  local formatieren=cat
  if command -v xcbeautify >/dev/null 2>&1; then formatieren=xcbeautify; fi
  set -o pipefail
  if ! xcodebuild "$@" 2>&1 | tee "$LAUF/logs/$name.log" | $formatieren; then
    echo "===== letzte Zeilen von $name.log ====="
    tail -n 60 "$LAUF/logs/$name.log"
    fehler_sammeln "$name"
    echo "FEHLER: xcodebuild ($name) ist fehlgeschlagen"
    exit 1
  fi
}

case "${1:-}" in
  projekt)
    if command -v xcodegen >/dev/null 2>&1; then
      XG=xcodegen
    else
      curl -fsSL -o /tmp/xcodegen.zip "https://github.com/yonaskolb/XcodeGen/releases/download/$XCODEGEN_VERSION/xcodegen.zip"
      rm -rf /tmp/xcodegen && unzip -q -o /tmp/xcodegen.zip -d /tmp
      XG=/tmp/xcodegen/bin/xcodegen
    fi
    "$XG" --version
    "$XG" generate --spec nativ/app/project.yml
    ;;
  bauen|bauen-tests)
    UDID=$(simulator)
    echo "Simulator: $UDID"
    AKTION=build
    if [ "$1" = bauen-tests ]; then AKTION=build-for-testing; fi
    # Mit Tests: Der Simulator fährt schon während des Baus hoch.
    if [ "$1" = bauen-tests ]; then
      (xcrun simctl boot "$UDID" 2>/dev/null || true; xcrun simctl bootstatus "$UDID" -b > "$LAUF/logs/simulator_start.log" 2>&1) &
    fi
    xcodebuild_log bau -project "$PROJEKT" -scheme "$SCHEMA" -configuration Debug \
      -destination "id=$UDID" -derivedDataPath "$ABGELEITET" $AKTION
    ;;
  bilder)
    UDID=$(simulator)
    echo "Simulator: $UDID"
    # xcodebuild reicht Umgebungs-Variablen mit TEST_RUNNER_ an den Test weiter (ohne den Vorsatz).
    export TEST_RUNNER_BILDER_ORDNER="$LAUF/bilder"
    simulator_bereit "$UDID"
    zeit "simulator bereit"
    # Prüfungen und Bilder-Test; die Vorführung (Bedien-Test) läuft nur in „video“.
    xcodebuild_log bilder_test -project "$PROJEKT" -scheme "$SCHEMA" -configuration Debug \
      -destination "id=$UDID" -derivedDataPath "$ABGELEITET" -parallel-testing-enabled NO \
      -skip-testing:OwnViewVorfuehrung test-without-building
    zeit "bilder-test fertig"
    grep -h "OWNVIEW_KONTRAST" "$LAUF/logs/bilder_test.log" || echo "WARNUNG: keine Zeile „OWNVIEW_KONTRAST“ im Log"
    ZEILE=$(grep -h -o "OWNVIEW_BILDER seiten=[0-9]* bilder=[0-9]*" "$LAUF/logs/bilder_test.log" | tail -n 1 || true)
    echo "${ZEILE:-WARNUNG: keine Zeile „OWNVIEW_BILDER“ im Log}"
    echo "Bilder:"; find "$LAUF/bilder" -type f | sort
    ANZAHL=$(find "$LAUF/bilder" -maxdepth 1 -name '*__*.png' | wc -l | tr -d ' ')
    SOLL=$(printf '%s' "$ZEILE" | sed -n 's/.*bilder=\([0-9]*\).*/\1/p')
    if [ -z "$SOLL" ] || [ "$ANZAHL" -ne "$SOLL" ]; then echo "FEHLER: $ANZAHL Bilder, erwartet ${SOLL:-?}"; exit 1; fi
    echo "Bilder ok: $ANZAHL"
    ;;
  start)
    UDID=$(simulator)
    echo "Simulator: $UDID"
    LOG="$LAUF/logs/start.log"
    APP="$ABGELEITET/Build/Products/Debug-iphonesimulator/OwnView.app"
    if [ ! -d "$APP" ]; then echo "FEHLER: $APP fehlt (zuerst nativ/app/ci.sh bauen)"; exit 1; fi
    simulator_bereit "$UDID"
    xcrun simctl ui "$UDID" appearance light || true
    xcrun simctl install "$UDID" "$APP"
    : > "$LOG"
    xcrun simctl launch --console-pty "$UDID" "$BUNDLE_ID" -beispiel > "$LOG" 2>&1 &
    GEFUNDEN=""
    for _ in $(seq 1 30); do
      if grep -q "OWNVIEW_NATIV_START ok" "$LOG"; then GEFUNDEN=ja; break; fi
      sleep 1
    done
    sleep 3
    xcrun simctl io "$UDID" screenshot "$LAUF/logs/start_bild.png" || true
    xcrun simctl terminate "$UDID" "$BUNDLE_ID" || true
    echo "===== Log der App ====="; cat "$LOG"
    if [ -z "$GEFUNDEN" ]; then echo "FEHLER: keine Zeile „OWNVIEW_NATIV_START ok“ binnen 30 s"; exit 1; fi
    echo "Start ok: $(grep -m 1 -o 'OWNVIEW_NATIV_START ok.*' "$LOG")"
    ;;
  video)
    # Die Vorführung bedient die App; währenddessen nimmt simctl den Bildschirm auf.
    # Absprache über leere Dateien in nativ/_lauf/video: start (App steht) → aufnahme (Aufnahme läuft) → ende (stoppen).
    UDID=$(simulator)
    echo "Simulator: $UDID"
    VIDEO="$LAUF/video"
    DATEI="$VIDEO/ablauf.mp4"
    LOG="$LAUF/logs/video_test.log"
    AUFNAHME_LOG="$LAUF/logs/video_aufnahme.log"
    rm -f "$VIDEO/start" "$VIDEO/aufnahme" "$VIDEO/ende" "$VIDEO/fehlt.txt" "$VIDEO/ersatz.txt" "$VIDEO"/baum_*.txt "$DATEI" "$VIDEO"/echt_*.png
    # Leere fehlt.txt von Anfang an: leer heißt, die Vorführung hat alles gefunden.
    : > "$VIDEO/fehlt.txt"
    simulator_bereit "$UDID"
    xcrun simctl ui "$UDID" appearance light || true
    zeit "simulator bereit"
    export TEST_RUNNER_VIDEO_ORDNER="$VIDEO"
    xcodebuild -project "$PROJEKT" -scheme "$SCHEMA" -configuration Debug \
      -destination "id=$UDID" -derivedDataPath "$ABGELEITET" \
      -parallel-testing-enabled NO \
      -only-testing:OwnViewVorfuehrung test-without-building > "$LOG" 2>&1 &
    TEST_PID=$!
    for _ in $(seq 1 300); do
      if [ -f "$VIDEO/start" ]; then break; fi
      if ! kill -0 "$TEST_PID" 2>/dev/null; then break; fi
      sleep 1
    done
    if [ ! -f "$VIDEO/start" ]; then
      kill "$TEST_PID" 2>/dev/null || true
      echo "===== letzte Zeilen von video_test.log ====="; tail -n 80 "$LOG"
      fehler_sammeln video_test
      echo "FEHLER: die Vorführung ist nicht gestartet (keine Datei start)"
      exit 1
    fi
    : > "$AUFNAHME_LOG"
    # Ein Hintergrund-Befehl erbt in bash „SIGINT ignorieren“; perl stellt das Zeichen wieder her, damit die Aufnahme sauber endet.
    perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV or die "exec: $!"' \
      xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$DATEI" > "$AUFNAHME_LOG" 2>&1 &
    AUFNAHME_PID=$!
    for _ in $(seq 1 50); do
      if grep -q "Recording started" "$AUFNAHME_LOG"; then break; fi
      sleep 0.2
    done
    : > "$VIDEO/aufnahme"
    # Höchstens 30 s: stoppen, sobald die Vorführung „ende“ meldet, spätestens nach 28 s.
    for _ in $(seq 1 56); do
      if [ -f "$VIDEO/ende" ]; then sleep 1; break; fi
      sleep 0.5
    done
    kill -INT "$AUFNAHME_PID" 2>/dev/null || true
    for _ in $(seq 1 50); do
      if ! kill -0 "$AUFNAHME_PID" 2>/dev/null; then break; fi
      sleep 0.2
    done
    kill -TERM "$AUFNAHME_PID" 2>/dev/null || true
    wait "$AUFNAHME_PID" 2>/dev/null || true
    TEST_ENDE=0
    wait "$TEST_PID" || TEST_ENDE=$?
    rm -f "$VIDEO/start" "$VIDEO/aufnahme" "$VIDEO/ende"
    echo "===== Aufnahme ====="; cat "$AUFNAHME_LOG"
    if [ "$TEST_ENDE" -ne 0 ]; then
      echo "===== letzte Zeilen von video_test.log ====="; tail -n 60 "$LOG"
      fehler_sammeln video_test
      echo "WARNUNG: xcodebuild (Vorführung) endete mit $TEST_ENDE"
    fi
    if [ -s "$VIDEO/fehlt.txt" ]; then
      echo "WARNUNG: Diese Elemente hat die Vorführung nicht gefunden (ihr Schritt fehlt im Video):"; cat "$VIDEO/fehlt.txt"
    else
      echo "fehlt.txt ist leer: die Vorführung hat alles gefunden"
    fi
    if [ ! -s "$DATEI" ]; then echo "FEHLER: kein Video entstanden ($DATEI)"; exit 1; fi
    if [ -s "$VIDEO/ersatz.txt" ]; then
      echo "HINWEIS: Hier half sich die Vorführung über Beschriftung oder Ersatz-Punkt:"; cat "$VIDEO/ersatz.txt"
    fi
    zeit "video fertig"
    echo "Video: $DATEI ($(wc -c < "$DATEI" | tr -d ' ') Bytes)"
    echo "Bildschirm-Fotos:"; find "$VIDEO" -maxdepth 1 -name 'echt_*.png' | sort
    ;;
  *)
    echo "Aufruf: nativ/app/ci.sh projekt|bauen|bauen-tests|bilder|start|video" >&2
    exit 2
    ;;
esac
