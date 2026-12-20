#!/usr/bin/env bash
# Bau-Schritte der nativen OwnView-App auf einem Mac (Codemagic, Workflow „nativ-pruefen“ in codemagic.yaml, ruft diese Datei auf).
# Übernommen aus Cutr (`_referenz/cutr/app/ci.sh`) und angepasst.
#
#   nativ/app/ci.sh projekt        Xcode-Projekt aus nativ/app/project.yml erzeugen (XcodeGen, lädt es bei Bedarf herunter)
#   nativ/app/ci.sh bauen          App für den Simulator bauen
#   nativ/app/ci.sh bauen-tests    App und Tests für den Simulator bauen; danach „archiv“ (unsigniert, Auftrag T1)
#   nativ/app/ci.sh archiv         Release-Archiv für echte iPhones → nativ/build/OwnView.xcarchive, danach Info.plist,
#                                  App-Symbol und Datenschutz-Manifest im Archiv prüfen (Zeilen „ARCHIV_PRUEFUNG …“).
#                                  Ohne Angaben unsigniert (Beweis im normalen Lauf, vorher läuft nativ/app/ci/testflight_test.sh).
#                                  Signiert nur über nativ/app/ci/testflight.sh: ARCHIV_SIGNIEREN=ja mit ASC_KEY_PFAD, ASC_KEY_ID,
#                                  ASC_ISSUER_ID, APPLE_TEAM_ID (automatische Signierung über den App-Store-Connect-Schlüssel).
#                                  BUILD_NUMMER setzt CFBundleVersion (sonst 1).
#   nativ/app/ci.sh bilder         Prüfungen (OwnViewTests) und Bilder-Test → nativ/_lauf/bilder/<name>__<groesse>.png
#   nativ/app/ci.sh start          App im Simulator starten; grün nur, wenn binnen 30 s „OWNVIEW_NATIV_START ok“ im Log steht
#   nativ/app/ci.sh video          Vorführungen (nativ/app/OwnViewVorfuehrung, je Bereich eine Klasse) bedienen die App, der
#                                  Bildschirm wird je Bereich aufgenommen → nativ/_lauf/video/ablauf_<bereich>.mp4 (je höchstens
#                                  20 s); fehlende Elemente und Videos in nativ/_lauf/video/fehlt.txt; dazu echte Bildschirm-Fotos
#                                  nativ/_lauf/video/echt_*.png
# „start“ und „video“ stellen den Simulator auf Hell (Hauptmodus der App).
#
# Logs, Bilder und Video liegen unter nativ/_lauf/. Scheitert ein Bau oder Test, stehen alle Fehler-Zeilen in
# nativ/_lauf/logs/fehler.txt (damit ein Lauf alle Fehler zeigt, nicht nur den ersten).
# Jeder Schritt hängt seine Dauer an nativ/_lauf/logs/zeit.txt an („<Schritt> <Sekunden>“).
set -euo pipefail
cd "$(dirname "$0")/../.."

XCODEGEN_VERSION=2.49.0
# OWNVIEW_LAUF / OWNVIEW_BAU nur für nativ/app/ci/testflight_test.sh (eigener Ordner, damit der Test keine echten Logs berührt).
LAUF="${OWNVIEW_LAUF:-$PWD/nativ/_lauf}"
BAU="${OWNVIEW_BAU:-$PWD/nativ/build}"
ABGELEITET="$BAU/dd"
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

# Auftrag T1: Was Apple beim Hochladen verlangt, im fertigen Archiv nachsehen. Jede Zeile „ARCHIV_PRUEFUNG ok|FEHLER …“.
archiv_wert() { # $1 = Info.plist, $2 = Schlüssel → Wert (leer, wenn er fehlt)
  plutil -extract "$2" raw -o - "$1" 2>/dev/null || true
}
archiv_pruefen() { # $1 = Archiv, $2 = erwartete Build-Nummer, $3 = signiert|unsigniert
  local app="$1/Products/Applications/OwnView.app" plist fehler=0 wert schluessel soll version
  plist="$app/Info.plist"
  # Die Version steht nur in project.yml (MARKETING_VERSION). Das App-Symbol trägt actool auf dem iPhone verschachtelt ein:
  # CFBundleIcons → CFBundlePrimaryIcon → CFBundleIconName (oben steht kein CFBundleIconName, Lauf 50545412459).
  version=$(awk -F'"' '/^ *MARKETING_VERSION:/ { print $2; exit }' nativ/app/project.yml)
  melde() { # $1 = ok|FEHLER, Rest = Text
    echo "ARCHIV_PRUEFUNG $*"
    if [ "$1" != ok ]; then fehler=1; fi
  }
  if [ ! -f "$plist" ]; then echo "FEHLER: $plist fehlt (Archiv leer?)"; exit 1; fi
  for schluessel_soll in \
      "CFBundleIdentifier=$BUNDLE_ID" \
      "CFBundleShortVersionString=$version" \
      "CFBundleVersion=$2" \
      "CFBundleDisplayName=OwnView" \
      "CFBundleIcons.CFBundlePrimaryIcon.CFBundleIconName=AppIcon" \
      "ITSAppUsesNonExemptEncryption=false" \
      "UIDeviceFamily.0=1"; do
    schluessel=${schluessel_soll%%=*}; soll=${schluessel_soll#*=}
    wert=$(archiv_wert "$plist" "$schluessel")
    if [ "$wert" = "$soll" ]; then melde ok "$schluessel = $wert"; else melde FEHLER "$schluessel = „${wert}“, erwartet „${soll}“"; fi
  done
  wert=$(archiv_wert "$plist" NSCameraUsageDescription)
  if [ -n "$wert" ]; then melde ok "NSCameraUsageDescription = $wert"; else melde FEHLER "NSCameraUsageDescription fehlt (Dokument-Kamera)"; fi
  for schluessel in MinimumOSVersion DTPlatformVersion DTSDKName DTXcode DTXcodeBuild; do
    echo "ARCHIV_PRUEFUNG info $schluessel = $(archiv_wert "$plist" "$schluessel")"
  done
  # Apple nimmt seit 28.04.2026 nur Bauten mit dem iOS-26-SDK (Xcode 26) oder neuer.
  wert=$(archiv_wert "$plist" DTPlatformVersion)
  if [ -n "$wert" ] && [ "${wert%%.*}" -ge 26 ] 2>/dev/null; then melde ok "SDK iOS $wert (Pflicht: 26 oder neuer)"; else melde FEHLER "SDK iOS „${wert}“, Apple verlangt 26 oder neuer"; fi
  if [ -f "$app/PrivacyInfo.xcprivacy" ] && plutil -lint "$app/PrivacyInfo.xcprivacy" >/dev/null; then
    melde ok "PrivacyInfo.xcprivacy im App-Paket, gültig"
  else
    melde FEHLER "PrivacyInfo.xcprivacy fehlt im App-Paket oder ist ungültig"
  fi
  if [ -f "$app/Assets.car" ] && xcrun assetutil --info "$app/Assets.car" 2>/dev/null | grep -q '"AppIcon"'; then
    melde ok "App-Symbol AppIcon in Assets.car; lose Dateien: $( (ls "$app" | grep -i '^AppIcon' || true) | tr '\n' ' ')"
  else
    melde FEHLER "App-Symbol AppIcon fehlt in Assets.car"
  fi
  if [ "$3" = signiert ]; then
    # Das Recht „Sign in with Apple“ muss in der Signatur stehen, sonst geht „Mit Apple fortfahren“ nicht.
    wert=$(codesign -d --entitlements - --xml "$app" 2>/dev/null || true)
    if printf '%s' "$wert" | grep -q "com.apple.developer.applesignin"; then melde ok "Signatur enthält Sign in with Apple"; else melde FEHLER "Signatur ohne Sign in with Apple"; fi
  fi
  if [ "$fehler" -ne 0 ]; then echo "FEHLER: Das Archiv erfüllt nicht alles, was Apple beim Hochladen verlangt (Zeilen ARCHIV_PRUEFUNG FEHLER)."; exit 1; fi
  echo "ARCHIV_PRUEFUNG fertig: $3, alles ok"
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
    # Auftrag T1: pruefen.yml (im Spiegel) hat keinen eigenen Schritt dafür, darum hängt das unsignierte Release-Archiv hier
    # am Bau-Schritt. Ein Swift-Fehler, der nur im Release-Bau auffällt, zeigt sich so im normalen Lauf.
    if [ "$1" = bauen-tests ] && [ "${ARCHIV_UEBERSPRINGEN:-nein}" != ja ]; then
      bash nativ/app/ci.sh archiv
    fi
    ;;
  archiv)
    # Release-Archiv für echte iPhones (generic/platform=iOS). Unsigniert oder, nur aus testflight.sh, automatisch signiert.
    ARCHIV="$BAU/OwnView.xcarchive"
    NUMMER="${BUILD_NUMMER:-1}"
    rm -rf "$ARCHIV"
    if [ "${ARCHIV_SIGNIEREN:-nein}" = ja ]; then
      for NAME in ASC_KEY_PFAD ASC_KEY_ID ASC_ISSUER_ID APPLE_TEAM_ID; do
        if [ -z "${!NAME:-}" ]; then echo "FEHLER: Für das signierte Archiv fehlt $NAME (Aufruf nur über nativ/app/ci/testflight.sh)."; exit 1; fi
      done
      if [ ! -f "$ASC_KEY_PFAD" ]; then echo "FEHLER: Die Schlüssel-Datei $ASC_KEY_PFAD fehlt (zuerst testflight.sh schluessel)."; exit 1; fi
      ART=signiert
      # Automatische Signierung: xcodebuild holt Zertifikat und Profil selbst über den App-Store-Connect-Schlüssel.
      SIGNIERUNG=(-allowProvisioningUpdates
        -authenticationKeyPath "$ASC_KEY_PFAD" -authenticationKeyID "$ASC_KEY_ID" -authenticationKeyIssuerID "$ASC_ISSUER_ID"
        DEVELOPMENT_TEAM="$APPLE_TEAM_ID" CODE_SIGN_STYLE=Automatic)
    else
      ART=unsigniert
      # Vorher die Logik des TestFlight-Skripts prüfen (ohne Schlüssel, wenige Sekunden): bricht ohne Secrets mit klarer Meldung ab.
      bash nativ/app/ci/testflight_test.sh
      SIGNIERUNG=(CODE_SIGNING_ALLOWED=NO CODE_SIGNING_REQUIRED=NO CODE_SIGN_IDENTITY="")
    fi
    echo "Archiv ($ART), Version aus project.yml, Build-Nummer $NUMMER"
    xcodebuild_log archiv -project "$PROJEKT" -scheme "$SCHEMA" -configuration Release \
      -destination "generic/platform=iOS" -derivedDataPath "$ABGELEITET" -archivePath "$ARCHIV" \
      CURRENT_PROJECT_VERSION="$NUMMER" "${SIGNIERUNG[@]}" archive
    archiv_pruefen "$ARCHIV" "$NUMMER" "$ART"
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
    # Auftrag L1: Einträge je Bereich des Katalogs (DatenTests).
    grep -h -o "OWNVIEW_KATALOG .*" "$LAUF/logs/bilder_test.log" | tail -n 1 || echo "WARNUNG: keine Zeile „OWNVIEW_KATALOG“ im Log"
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
    # Die Vorführungen (je Bereich eine Klasse in nativ/app/OwnViewVorfuehrung, Auftrag L1) bedienen die App nacheinander in einem
    # xcodebuild-Lauf; für jede nimmt simctl den Bildschirm als eigenes Video auf: nativ/_lauf/video/ablauf_<bereich>.mp4.
    # Absprache je Bereich über leere Dateien in nativ/_lauf/video: start_<bereich> (App steht) → aufnahme_<bereich> (Aufnahme
    # läuft) → ende_<bereich> (stoppen). Jede Aufnahme endet bei „ende“, spätestens nach 20 s.
    UDID=$(simulator)
    echo "Simulator: $UDID"
    VIDEO="$LAUF/video"
    LOG="$LAUF/logs/video_test.log"
    AUFNAHME_LOG="$LAUF/logs/video_aufnahme.log"
    rm -f "$VIDEO"/start_* "$VIDEO"/aufnahme_* "$VIDEO"/ende_* "$VIDEO/fehlt.txt" "$VIDEO"/baum_*.txt "$VIDEO"/ablauf*.mp4 "$VIDEO"/echt_*.png
    # Die Bereiche: jede Klasse, die von VorfuehrungBasis erbt; der Name ohne „Vorfuehrung“, klein (wie `bereich` in Swift).
    BEREICHE=$(grep -h -o -E 'class Vorfuehrung[A-Za-z]+: VorfuehrungBasis' nativ/app/OwnViewVorfuehrung/*.swift \
      | sed -E 's/^class Vorfuehrung([A-Za-z]+):.*/\1/' | tr 'A-Z' 'a-z' | sort || true)
    echo "Vorführungen: $(echo $BEREICHE)"
    if [ -z "$BEREICHE" ]; then echo "FEHLER: keine Vorführung gefunden (class Vorfuehrung…: VorfuehrungBasis)"; exit 1; fi
    # Leere fehlt.txt von Anfang an: leer heißt, die Vorführungen haben alles gefunden.
    : > "$VIDEO/fehlt.txt"
    : > "$AUFNAHME_LOG"
    simulator_bereit "$UDID"
    xcrun simctl ui "$UDID" appearance light || true
    zeit "simulator bereit"
    export TEST_RUNNER_VIDEO_ORDNER="$VIDEO"
    xcodebuild -project "$PROJEKT" -scheme "$SCHEMA" -configuration Debug \
      -destination "id=$UDID" -derivedDataPath "$ABGELEITET" \
      -parallel-testing-enabled NO \
      -only-testing:OwnViewVorfuehrung test-without-building > "$LOG" 2>&1 &
    TEST_PID=$!
    # Höchstens 20 min für alle Vorführungen zusammen (der ganze GitHub-Lauf darf 45 min dauern; Bauen, Bilder und Start
    # brauchten in D4B zusammen etwa 12 min).
    FRIST=$((SECONDS + 1200))
    while kill -0 "$TEST_PID" 2>/dev/null; do
      if [ "$SECONDS" -ge "$FRIST" ]; then
        echo "WARNUNG: Die Vorführungen brauchen länger als 20 min; xcodebuild wird beendet."
        kill "$TEST_PID" 2>/dev/null || true
        break
      fi
      MARKE=$(find "$VIDEO" -maxdepth 1 -name 'start_*' | head -n 1)
      if [ -z "$MARKE" ]; then sleep 0.5; continue; fi
      BEREICH=$(basename "$MARKE"); BEREICH=${BEREICH#start_}
      rm -f "$MARKE"
      DATEI="$VIDEO/ablauf_$BEREICH.mp4"
      echo "===== Aufnahme $BEREICH =====" >> "$AUFNAHME_LOG"
      TEIL_LOG="$LAUF/logs/video_aufnahme_$BEREICH.log"
      # Ein Hintergrund-Befehl erbt in bash „SIGINT ignorieren“; perl stellt das Zeichen wieder her, damit die Aufnahme sauber endet.
      perl -e '$SIG{INT} = "DEFAULT"; exec @ARGV or die "exec: $!"' \
        xcrun simctl io "$UDID" recordVideo --codec=h264 --force "$DATEI" > "$TEIL_LOG" 2>&1 &
      AUFNAHME_PID=$!
      for _ in $(seq 1 50); do
        if grep -q "Recording started" "$TEIL_LOG"; then break; fi
        sleep 0.2
      done
      : > "$VIDEO/aufnahme_$BEREICH"
      # Höchstens 20 s: stoppen, sobald die Vorführung „ende_<bereich>“ meldet, spätestens nach 20 s.
      for _ in $(seq 1 40); do
        if [ -f "$VIDEO/ende_$BEREICH" ]; then sleep 1; break; fi
        sleep 0.5
      done
      kill -INT "$AUFNAHME_PID" 2>/dev/null || true
      for _ in $(seq 1 50); do
        if ! kill -0 "$AUFNAHME_PID" 2>/dev/null; then break; fi
        sleep 0.2
      done
      kill -TERM "$AUFNAHME_PID" 2>/dev/null || true
      wait "$AUFNAHME_PID" 2>/dev/null || true
      cat "$TEIL_LOG" >> "$AUFNAHME_LOG"
      rm -f "$VIDEO/aufnahme_$BEREICH" "$VIDEO/ende_$BEREICH" "$TEIL_LOG"
      zeit "video $BEREICH"
    done
    TEST_ENDE=0
    wait "$TEST_PID" || TEST_ENDE=$?
    rm -f "$VIDEO"/start_* "$VIDEO"/aufnahme_* "$VIDEO"/ende_*
    echo "===== Aufnahmen ====="; cat "$AUFNAHME_LOG"
    if [ "$TEST_ENDE" -ne 0 ]; then
      echo "===== letzte Zeilen von video_test.log ====="; tail -n 60 "$LOG"
      fehler_sammeln video_test
      echo "WARNUNG: xcodebuild (Vorführungen) endete mit $TEST_ENDE"
    fi
    # Jede Vorführung braucht ihr Video; eine fehlende steht in fehlt.txt.
    VIDEOS=0
    for BEREICH in $BEREICHE; do
      DATEI="$VIDEO/ablauf_$BEREICH.mp4"
      if [ -s "$DATEI" ]; then
        VIDEOS=$((VIDEOS + 1))
        echo "Video $BEREICH: $DATEI ($(wc -c < "$DATEI" | tr -d ' ') Bytes)"
      else
        echo "$BEREICH: kein Video (ablauf_$BEREICH.mp4)" >> "$VIDEO/fehlt.txt"
      fi
    done
    if [ -s "$VIDEO/fehlt.txt" ]; then
      echo "WARNUNG: Diese Elemente oder Videos fehlen (ihr Schritt fehlt im Video):"; cat "$VIDEO/fehlt.txt"
    else
      echo "fehlt.txt ist leer: die Vorführungen haben alles gefunden"
    fi
    if [ "$VIDEOS" -eq 0 ]; then
      echo "===== letzte Zeilen von video_test.log ====="; tail -n 80 "$LOG"
      echo "FEHLER: kein Video entstanden (nativ/_lauf/video/ablauf_<bereich>.mp4)"
      exit 1
    fi
    zeit "video fertig"
    echo "Videos: $VIDEOS von $(echo $BEREICHE | wc -w | tr -d ' ')"
    echo "Bildschirm-Fotos:"; find "$VIDEO" -maxdepth 1 -name 'echt_*.png' | sort
    ;;
  *)
    echo "Aufruf: nativ/app/ci.sh projekt|bauen|bauen-tests|archiv|bilder|start|video" >&2
    exit 2
    ;;
esac
