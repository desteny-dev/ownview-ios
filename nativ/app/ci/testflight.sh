#!/usr/bin/env bash
# OwnView zu TestFlight (Auftrag T1, 19.12.2026). Wird vom GitHub-Workflow „TestFlight“ (nativ/app/ci/testflight.yml) aufgerufen,
# Schritt für Schritt, damit jeder Schritt ein eigenes Log hat. Anleitung für Jonathan: nativ/ANLEITUNG_TESTFLIGHT.md.
#
#   testflight.sh geheimnisse   prüft die vier GitHub-Secrets (ASC_KEY_ID, ASC_ISSUER_ID, ASC_KEY_P8, APPLE_TEAM_ID); fehlt
#                               eines oder hat es offensichtlich die falsche Form, je ein deutscher Satz und Ende 1. Läuft in
#                               Sekunden, vor jedem Mac-Schritt.
#   testflight.sh nummer        legt die Build-Nummer fest und zeigt sie: Datum und Uhrzeit UTC (yyyyMMddHHmm), außer
#                               BUILD_NUMMER oder BUILD_NUMMER_EINGABE ist gesetzt; auf GitHub über GITHUB_ENV an die späteren
#                               Schritte (Begründung bei nummer_setzen)
#   testflight.sh schluessel    schreibt ASC_KEY_P8 nach ~/private_keys/AuthKey_<ASC_KEY_ID>.p8 (nur auf dem Mac-Rechner von
#                               GitHub, nie ins Repo; dort sucht auch altool)
#   testflight.sh archiv        signiertes Release-Archiv (nativ/app/ci.sh archiv mit automatischer Signierung)
#   testflight.sh export        IPA für App Store Connect → nativ/build/ipa/OwnView.ipa, prüft die Signatur in der IPA
#   testflight.sh hochladen     lädt die IPA zu App Store Connect hoch (danach erscheint sie in TestFlight)
#   testflight.sh aufraeumen    löscht Schlüssel-Datei und Export-Einstellungen
#   testflight.sh alles         alles der Reihe nach (zum Ausprobieren auf einem Mac)
#
# Nie `set -x`: die Werte der Secrets dürfen in keinem Log stehen (GitHub schwärzt sie zusätzlich).
# Läuft mit dem bash 3.2 von macOS und mit Git Bash (Test: nativ/app/ci/testflight_test.sh).
set -euo pipefail
cd "$(dirname "$0")/../../.."

GEHEIMNISSE="ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID"
SCHLUESSEL_ORDNER="${HOME}/private_keys"
BAU="${OWNVIEW_BAU:-$PWD/nativ/build}"
ARCHIV="$BAU/OwnView.xcarchive"
EXPORT="$BAU/ipa"
IPA="$EXPORT/OwnView.ipa"
EXPORT_OPTIONEN="$BAU/ExportOptions.plist"
LOGS="${OWNVIEW_LAUF:-$PWD/nativ/_lauf}/logs"
ANLEITUNG="nativ/ANLEITUNG_TESTFLIGHT.md"
SECRETS_ORT="GitHub → desteny-dev/ownview-ios → Settings → Secrets and variables → Actions"

# Meldung, die GitHub zusätzlich oben im Lauf als Fehler zeigt.
fehler() {
  echo "FEHLER: $*"
  if [ -n "${GITHUB_ACTIONS:-}" ]; then echo "::error::$*"; fi
}

ohne_leerzeichen() { printf '%s' "$1" | tr -d '[:space:]'; }

# Erklärt in einem Satz, was in dem Secret stehen soll.
inhalt() {
  case "$1" in
    ASC_KEY_ID) echo "die Schlüssel-ID des App-Store-Connect-API-Schlüssels (10 Zeichen)" ;;
    ASC_ISSUER_ID) echo "die Issuer-ID von der Seite der API-Schlüssel" ;;
    ASC_KEY_P8) echo "der ganze Inhalt der heruntergeladenen Datei AuthKey_….p8" ;;
    APPLE_TEAM_ID) echo "die Team-ID aus dem Apple-Developer-Konto (10 Zeichen)" ;;
  esac
}

geheimnisse() {
  local name wert kurz fehlt=0
  for name in $GEHEIMNISSE; do
    wert="${!name:-}"
    if [ -z "$(ohne_leerzeichen "$wert")" ]; then
      fehler "Das GitHub-Secret $name fehlt; trag unter „${SECRETS_ORT}“ $(inhalt "$name") ein (siehe $ANLEITUNG)."
      fehlt=1
    fi
  done
  if [ "$fehlt" -ne 0 ]; then
    echo "Abbruch vor dem Bauen: ohne alle vier Secrets kann der Lauf die App nicht signieren und nicht hochladen."
    exit 1
  fi
  # Grobe Form, damit ein vertauschter Wert nicht erst nach 20 Minuten auffällt (die Werte selbst stehen nie im Log).
  kurz=$(ohne_leerzeichen "$ASC_KEY_ID")
  if ! printf '%s' "$kurz" | grep -Eq '^[A-Z0-9]{10}$'; then
    fehler "Das GitHub-Secret ASC_KEY_ID hat nicht die Form einer Schlüssel-ID (10 Großbuchstaben oder Ziffern, z. B. 2X9R4HXF34)."
    fehlt=1
  fi
  kurz=$(ohne_leerzeichen "$APPLE_TEAM_ID")
  if ! printf '%s' "$kurz" | grep -Eq '^[A-Z0-9]{10}$'; then
    fehler "Das GitHub-Secret APPLE_TEAM_ID hat nicht die Form einer Team-ID (10 Großbuchstaben oder Ziffern)."
    fehlt=1
  fi
  kurz=$(ohne_leerzeichen "$ASC_ISSUER_ID")
  if ! printf '%s' "$kurz" | grep -Eiq '^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$'; then
    fehler "Das GitHub-Secret ASC_ISSUER_ID hat nicht die Form einer Issuer-ID (z. B. 57246542-96fe-1a63-e053-0824d011072a)."
    fehlt=1
  fi
  if ! printf '%s' "$ASC_KEY_P8" | grep -q -- '-----BEGIN PRIVATE KEY-----' \
     || ! printf '%s' "$ASC_KEY_P8" | grep -q -- '-----END PRIVATE KEY-----'; then
    fehler "Das GitHub-Secret ASC_KEY_P8 enthält keinen privaten Schlüssel; kopier den ganzen Inhalt der .p8-Datei hinein, mit den Zeilen BEGIN und END PRIVATE KEY."
    fehlt=1
  fi
  if [ "$fehlt" -ne 0 ]; then
    echo "Abbruch vor dem Bauen: mindestens ein Secret hat die falsche Form."
    exit 1
  fi
  if [ "${GEHEIMNISSE_STILL:-nein}" != ja ]; then echo "Alle vier Secrets sind da: $GEHEIMNISSE"; fi
}

# Setzt NUMMER (ohne Unter-Shell, damit eine Fehler-Meldung sichtbar bleibt und der Abbruch wirkt).
# Regel (Nachtrag T1): Die Build-Nummer muss höher sein als jede bisherige der App, auch als die alten Codemagic-Nummern
# (dort „letzte TestFlight-Nummer + 1“, also kleine Zahlen). Darum Datum und Uhrzeit in UTC, yyyyMMddHHmm (z. B. 202612192305):
# steigt mit jedem Lauf von selbst, liegt weit über den alten Nummern und braucht keine Abfrage bei Apple.
# Reihenfolge: BUILD_NUMMER (vom Schritt „nummer“ über GITHUB_ENV an die späteren Schritte weitergegeben, oder von Hand)
# → BUILD_NUMMER_EINGABE (Feld „Build-Nummer“ beim Start) → jetzt.
nummer_setzen() {
  local n quelle=BUILD_NUMMER
  n=$(ohne_leerzeichen "${BUILD_NUMMER:-}")
  if [ -z "$n" ]; then n=$(ohne_leerzeichen "${BUILD_NUMMER_EINGABE:-}"); quelle=Eingabe; fi
  if [ -n "$n" ]; then
    if ! printf '%s' "$n" | grep -Eq '^[0-9]+(\.[0-9]+){0,2}$'; then
      fehler "Die Build-Nummer „${n}“ ($quelle) ist keine gültige Nummer (nur Ziffern, höchstens zwei Punkte, z. B. 202612192305)."
      exit 1
    fi
    NUMMER=$n; return
  fi
  NUMMER=$(date -u +%Y%m%d%H%M)
}

schluessel_pfad() { echo "$SCHLUESSEL_ORDNER/AuthKey_$(ohne_leerzeichen "$ASC_KEY_ID").p8"; }

schluessel() {
  GEHEIMNISSE_STILL=ja geheimnisse
  local pfad
  pfad=$(schluessel_pfad)
  mkdir -p "$SCHLUESSEL_ORDNER"
  chmod 700 "$SCHLUESSEL_ORDNER" 2>/dev/null || true
  ( umask 077; printf '%s\n' "$ASC_KEY_P8" | tr -d '\r' > "$pfad" )
  chmod 600 "$pfad" 2>/dev/null || true
  echo "Schlüssel-Datei liegt bereit: $pfad (nur auf diesem Rechner, wird am Ende gelöscht)"
}

schluessel_da() {
  if [ ! -f "$(schluessel_pfad)" ]; then
    fehler "Die Schlüssel-Datei fehlt; zuerst „testflight.sh schluessel“ ausführen."
    exit 1
  fi
}

archiv() {
  GEHEIMNISSE_STILL=ja geheimnisse
  schluessel_da
  nummer_setzen
  echo "Signiertes Archiv, Build-Nummer $NUMMER"
  ARCHIV_SIGNIEREN=ja ASC_KEY_PFAD="$(schluessel_pfad)" ASC_KEY_ID="$(ohne_leerzeichen "$ASC_KEY_ID")" \
    ASC_ISSUER_ID="$(ohne_leerzeichen "$ASC_ISSUER_ID")" APPLE_TEAM_ID="$(ohne_leerzeichen "$APPLE_TEAM_ID")" \
    BUILD_NUMMER="$NUMMER" bash nativ/app/ci.sh archiv
}

# Export-Einstellungen für App Store Connect; entsteht bei jedem Lauf neu (nicht im Repo, weil die Team-ID darin steht).
export_optionen() {
  mkdir -p "$BAU"
  cat > "$EXPORT_OPTIONEN" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<key>method</key>
	<string>app-store-connect</string>
	<key>destination</key>
	<string>export</string>
	<key>signingStyle</key>
	<string>automatic</string>
	<key>teamID</key>
	<string>$(ohne_leerzeichen "$APPLE_TEAM_ID")</string>
	<key>uploadSymbols</key>
	<true/>
	<key>manageAppVersionAndBuildNumber</key>
	<false/>
</dict>
</plist>
PLIST
  echo "Export-Einstellungen: $EXPORT_OPTIONEN (app-store-connect, automatische Signierung)"
}

export_ipa() {
  GEHEIMNISSE_STILL=ja geheimnisse
  schluessel_da
  if [ ! -d "$ARCHIV" ]; then fehler "Das Archiv $ARCHIV fehlt; zuerst „testflight.sh archiv“."; exit 1; fi
  export_optionen
  rm -rf "$EXPORT"
  mkdir -p "$LOGS"
  if ! xcodebuild -exportArchive -archivePath "$ARCHIV" -exportPath "$EXPORT" -exportOptionsPlist "$EXPORT_OPTIONEN" \
      -allowProvisioningUpdates -authenticationKeyPath "$(schluessel_pfad)" \
      -authenticationKeyID "$(ohne_leerzeichen "$ASC_KEY_ID")" -authenticationKeyIssuerID "$(ohne_leerzeichen "$ASC_ISSUER_ID")" \
      2>&1 | tee "$LOGS/export.log"; then
    grep -E 'error:|Error Domain|No profiles|No signing certificate|Cloud signing permission' "$LOGS/export.log" | sort -u || true
    fehler "Der Export der IPA ist fehlgeschlagen (Log export.log). Häufigste Ursache: Der API-Schlüssel hat nicht die Rolle Admin (siehe $ANLEITUNG)."
    exit 1
  fi
  if [ ! -s "$IPA" ]; then fehler "Nach dem Export fehlt $IPA."; exit 1; fi
  # Signatur in der IPA: Verteilungs-Profil (kein get-task-allow) und Sign in with Apple.
  local auspacken rechte
  auspacken="$BAU/ipa_inhalt"
  rm -rf "$auspacken"; mkdir -p "$auspacken"
  unzip -q -o "$IPA" -d "$auspacken"
  rechte=$(codesign -d --entitlements - --xml "$auspacken/Payload/OwnView.app" 2>/dev/null || true)
  rm -rf "$auspacken"
  if ! printf '%s' "$rechte" | grep -q 'com.apple.developer.applesignin'; then
    fehler "Die signierte App hat das Recht Sign in with Apple nicht; in developer.apple.com bei der App-ID at.desteny.ownview „Sign In with Apple“ einschalten."
    exit 1
  fi
  if printf '%s' "$rechte" | tr -d '[:space:]' | grep -q '<key>get-task-allow</key><true/>'; then
    fehler "Die IPA ist mit einem Entwickler-Profil signiert (get-task-allow); App Store Connect nimmt sie nicht an."
    exit 1
  fi
  echo "IPA fertig: $IPA ($(wc -c < "$IPA" | tr -d ' ') Bytes), Signatur mit Sign in with Apple, Verteilungs-Profil"
}

hochladen() {
  GEHEIMNISSE_STILL=ja geheimnisse
  schluessel_da
  if [ ! -s "$IPA" ]; then fehler "Die IPA $IPA fehlt; zuerst „testflight.sh export“."; exit 1; fi
  mkdir -p "$LOGS"
  # altool sucht die Schlüssel-Datei AuthKey_<ID>.p8 selbst in ~/private_keys.
  if ! xcrun altool --upload-app --type ios --file "$IPA" \
      --apiKey "$(ohne_leerzeichen "$ASC_KEY_ID")" --apiIssuer "$(ohne_leerzeichen "$ASC_ISSUER_ID")" \
      --output-format normal 2>&1 | tee "$LOGS/hochladen.log"; then
    fehler "Das Hochladen zu App Store Connect ist fehlgeschlagen (Log hochladen.log). Gibt es die App at.desteny.ownview in App Store Connect, und ist die Build-Nummer neu?"
    exit 1
  fi
  if grep -Eqi 'ERROR ITMS|UPLOAD FAILED|error:' "$LOGS/hochladen.log"; then
    fehler "App Store Connect hat den Upload abgelehnt (Zeilen mit ERROR in hochladen.log)."
    exit 1
  fi
  nummer_setzen
  echo "Hochgeladen: Build $NUMMER. In 5 bis 30 Minuten steht er in App Store Connect unter TestFlight (Apple prüft ihn vorher automatisch)."
}

aufraeumen() {
  if [ -n "${ASC_KEY_ID:-}" ]; then rm -f "$(schluessel_pfad)"; fi
  rm -f "$SCHLUESSEL_ORDNER"/AuthKey_*.p8 "$EXPORT_OPTIONEN"
  rmdir "$SCHLUESSEL_ORDNER" 2>/dev/null || true
  echo "Aufgeräumt: keine Schlüssel-Datei mehr auf diesem Rechner"
}

case "${1:-}" in
  geheimnisse) geheimnisse ;;
  nummer)
    nummer_setzen
    # Einmal festlegen und an die späteren Schritte geben, damit Archiv und Meldungen dieselbe Nummer haben.
    if [ -n "${GITHUB_ENV:-}" ]; then echo "BUILD_NUMMER=$NUMMER" >> "$GITHUB_ENV"; fi
    echo "$NUMMER" ;;
  schluessel) schluessel ;;
  archiv) archiv ;;
  export) export_ipa ;;
  hochladen) hochladen ;;
  aufraeumen) aufraeumen ;;
  alles)
    geheimnisse
    trap aufraeumen EXIT
    schluessel
    bash nativ/app/ci.sh projekt
    archiv
    export_ipa
    hochladen
    ;;
  *)
    echo "Aufruf: nativ/app/ci/testflight.sh geheimnisse|nummer|schluessel|archiv|export|hochladen|aufraeumen|alles" >&2
    exit 2
    ;;
esac
