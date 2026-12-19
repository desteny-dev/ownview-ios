#!/usr/bin/env bash
# Test des TestFlight-Skripts (Auftrag T1) ohne Apple-Schlüssel und ohne Mac-Werkzeuge: xcodebuild, xcrun, xcodegen, plutil,
# codesign, unzip und curl sind hier Attrappen, die ihre Aufrufe in eine Datei schreiben.
# Geprüft wird:
#   1. Fehlt ein Secret (oder ist es nur Leerzeichen), bricht „geheimnisse“ mit Ende 1 ab und nennt genau dieses Secret in einem
#      deutschen Satz; „alles“ ruft dann kein einziges Mac-Werkzeug auf (läuft nicht 20 Minuten umsonst).
#   2. Falsche Form (Key-ID, Team-ID, Issuer-ID, .p8 ohne Schlüssel) bricht ebenso ab; kein Secret-Wert steht in der Ausgabe.
#   3. Build-Nummer aus Lauf-Nummer, Versuch und Eingabe.
#   4. Schlüssel-Datei: richtiger Name und Inhalt, nach „aufraeumen“ weg.
#   5. Mit allen Secrets: „alles“ ruft XcodeGen, signiertes Archiv (automatische Signierung mit Schlüssel und Team, Build-Nummer),
#      Export (app-store-connect, automatisch) und Hochladen (altool mit Schlüssel) in dieser Reihenfolge; danach keine Schlüssel-Datei.
# Läuft mit Git Bash (vor_push Regel 24) und mit dem bash 3.2 von macOS (nativ/app/ci.sh archiv, also in jedem GitHub-Lauf).
#   bash nativ/app/ci/testflight_test.sh      Ende 0 = alles grün
set -uo pipefail
cd "$(dirname "$0")/../../.."
SKRIPT=nativ/app/ci/testflight.sh

BASIS="${RUNNER_TEMP:-$PWD/nativ/build}"
mkdir -p "$BASIS"
# Aus Node gestartet erbt Git Bash PWD als „C:/…“; der Doppelpunkt würde PATH="$ATTRAPPEN:$PATH" zerteilen. pwd -P gibt „/c/…“.
BASIS=$(cd "$BASIS" && pwd -P)
TMP=$(mktemp -d "$BASIS/testflight_test.XXXXXX")
trap 'rm -rf "$TMP"' EXIT
ATTRAPPEN="$TMP/attrappen"
AUFRUFE="$TMP/aufrufe.txt"
mkdir -p "$ATTRAPPEN" "$TMP/home"
: > "$AUFRUFE"

ROT=0
GRUEN=0
ok() { GRUEN=$((GRUEN + 1)); echo "  ok    $*"; }
rot() { ROT=$((ROT + 1)); echo "  ROT   $*"; }

# ---------- Attrappen ----------
attrappe() { # $1 = Name, Rest der Eingabe = Rumpf
  { echo '#!/usr/bin/env bash'; echo "echo \"$1 \$*\" >> \"$AUFRUFE\""; cat; } > "$ATTRAPPEN/$1"
  chmod +x "$ATTRAPPEN/$1"
}
attrappe curl <<'EOF'
exit 1
EOF
attrappe xcodegen <<'EOF'
exit 0
EOF
# xcodebuild: archive legt ein Archiv mit Info.plist (hier „Schlüssel=Wert“), Manifest und Assets.car an;
# -exportArchive legt die IPA an und schreibt die Export-Einstellungen mit ins Aufruf-Protokoll.
attrappe xcodebuild <<'EOF'
archiv="" export="" optionen="" nummer=""
while [ $# -gt 0 ]; do
  case "$1" in
    -archivePath) archiv=$2; shift ;;
    -exportPath) export=$2; shift ;;
    -exportOptionsPlist) optionen=$2; shift ;;
    CURRENT_PROJECT_VERSION=*) nummer=${1#CURRENT_PROJECT_VERSION=} ;;
  esac
  shift
done
if [ -n "$export" ]; then
  tr -d '\t\n' < "$optionen" | sed 's/^/EXPORT_OPTIONEN /' >> "$AUFRUFE_DATEI"; echo >> "$AUFRUFE_DATEI"
  mkdir -p "$export"; echo "ipa" > "$export/OwnView.ipa"
elif [ -n "$archiv" ]; then
  app="$archiv/Products/Applications/OwnView.app"
  mkdir -p "$app"
  printf '%s\n' "CFBundleIdentifier=at.desteny.ownview" "CFBundleShortVersionString=$(awk -F'"' '/^ *MARKETING_VERSION:/ { print $2; exit }' nativ/app/project.yml)" \
    "CFBundleVersion=$nummer" "CFBundleDisplayName=OwnView" "CFBundleIcons.CFBundlePrimaryIcon.CFBundleIconName=AppIcon" "ITSAppUsesNonExemptEncryption=false" \
    "UIDeviceFamily.0=1" "NSCameraUsageDescription=Zum Scannen" "DTPlatformVersion=26.2" "MinimumOSVersion=26.0" > "$app/Info.plist"
  echo "manifest" > "$app/PrivacyInfo.xcprivacy"; echo "car" > "$app/Assets.car"
fi
echo "** ATTRAPPE OK **"
EOF
attrappe plutil <<'EOF'
if [ "$1" = -lint ]; then exit 0; fi
if [ "$1" = -extract ]; then # plutil -extract <Schlüssel> raw -o - <Datei>
  wert=$(grep "^$2=" "$6" | head -n 1); [ -n "$wert" ] || exit 1; echo "${wert#*=}"; exit 0
fi
exit 1
EOF
attrappe codesign <<'EOF'
echo '<plist><dict><key>com.apple.developer.applesignin</key><array><string>Default</string></array><key>get-task-allow</key><false/></dict></plist>'
EOF
attrappe unzip <<'EOF'
ziel=""
while [ $# -gt 0 ]; do [ "$1" = -d ] && { ziel=$2; shift; }; shift; done
mkdir -p "$ziel/Payload/OwnView.app"
EOF
attrappe xcrun <<'EOF'
case "$1" in
  assetutil) echo '[{"Name" : "AppIcon"}]' ;;
  altool) echo "UPLOAD SUCCEEDED with no errors" ;;
esac
EOF

# Gleiche Umgebung für jeden Aufruf: Attrappen vorn im PATH, eigene Ordner, keine echten Secrets aus der Umgebung.
lauf() { # Rest = Argumente; Ausgabe nach $AUSGABE, Ende-Code nach $ENDE
  AUSGABE=$(env -u ASC_KEY_ID -u ASC_ISSUER_ID -u ASC_KEY_P8 -u APPLE_TEAM_ID -u BUILD_NUMMER \
    -u GITHUB_RUN_NUMBER -u GITHUB_RUN_ATTEMPT -u GITHUB_ACTIONS -u GITHUB_ENV -u BUILD_NUMMER_EINGABE \
    PATH="$ATTRAPPEN:$PATH" HOME="$TMP/home" OWNVIEW_BAU="$TMP/bau" OWNVIEW_LAUF="$TMP/lauf" AUFRUFE_DATEI="$AUFRUFE" \
    "$@" 2>&1)
  ENDE=$?
  # Git Bash ohne /tmp meldet das bei jedem Start; gehört nicht zur Ausgabe des Skripts.
  AUSGABE=$(printf '%s\n' "$AUSGABE" | grep -v 'warning: could not find /tmp' || true)
}
KEY_ID=AB12CD34EF
ISSUER=69a6de7e-1234-47e3-e053-5b8c7c11a4d1
TEAM=Z9Y8X7W6V5
P8_KERN=MIGTAgEAMBMGByqGSM49AgEGCCqGSM49AwEHBHkwdwIBAQQgERFUNDENTESTSCHLUESSEL
P8="-----BEGIN PRIVATE KEY-----
$P8_KERN
-----END PRIVATE KEY-----"
ALLE=(ASC_KEY_ID="$KEY_ID" ASC_ISSUER_ID="$ISSUER" ASC_KEY_P8="$P8" APPLE_TEAM_ID="$TEAM")

enthaelt() { printf '%s' "$AUSGABE" | grep -F -q -- "$1"; }

echo "== 0. Syntax"
for datei in nativ/app/ci/testflight.sh nativ/app/ci.sh nativ/app/ci/testflight_test.sh; do
  if bash -n "$datei"; then ok "bash -n $datei"; else rot "bash -n $datei"; fi
  # bash 3.2 (macOS) zählt die Bytes von „“ zum Variablennamen: Dollar-wert-Anführungszeichen wird zu einer unbekannten Variable und bricht mit
  # set -u ab (GitHub-Lauf 50543453156). Darum steht vor einem Nicht-ASCII-Zeichen immer ${name} (mit Klammern).
  treffer=$(LC_ALL=C grep -n -E '[$][A-Za-z_][A-Za-z0-9_]*[^[:alnum:][:punct:][:space:]]' "$datei" || true)
  if [ -z "$treffer" ]; then ok "bash 3.2: keine Variable direkt vor einem Umlaut oder „“ in $datei"; else rot "bash 3.2: \${name} nötig in $datei: $treffer"; fi
done

echo "== 1. Fehlende Secrets"
lauf bash "$SKRIPT" geheimnisse
if [ "$ENDE" -eq 1 ]; then ok "ohne Secrets: Ende 1"; else rot "ohne Secrets: Ende $ENDE statt 1"; fi
for name in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
  if enthaelt "Das GitHub-Secret $name fehlt"; then ok "ohne Secrets: nennt $name"; else rot "ohne Secrets: $name nicht genannt"; fi
done
for name in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
  for leer in "" "   "; do
    argumente=()
    for paar in "${ALLE[@]}"; do
      if [ "${paar%%=*}" = "$name" ]; then argumente+=("$name=$leer"); else argumente+=("$paar"); fi
    done
    lauf "${argumente[@]}" bash "$SKRIPT" geheimnisse
    andere=0
    for anderer in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
      if [ "$anderer" != "$name" ] && enthaelt "Das GitHub-Secret $anderer fehlt"; then andere=1; fi
    done
    if [ "$ENDE" -eq 1 ] && enthaelt "Das GitHub-Secret $name fehlt; trag unter" && enthaelt "ANLEITUNG_TESTFLIGHT.md" && [ "$andere" -eq 0 ]; then
      ok "nur $name fehlt („${leer}“): Ende 1, ein klarer Satz nur zu $name"
    else
      rot "nur $name fehlt („${leer}“): Ende $ENDE, Ausgabe: $AUSGABE"
    fi
  done
done
: > "$AUFRUFE"
lauf ASC_KEY_ID="$KEY_ID" bash "$SKRIPT" alles
MAC=$(grep -c -E '^(xcodebuild|xcrun|xcodegen|curl|codesign|plutil)' "$AUFRUFE" || true)
if [ "$ENDE" -eq 1 ] && [ "$MAC" -eq 0 ] && [ ! -d "$TMP/home/private_keys" ]; then
  ok "„alles“ mit fehlenden Secrets: Abbruch, kein Mac-Werkzeug aufgerufen, keine Schlüssel-Datei"
else
  rot "„alles“ mit fehlenden Secrets: Ende $ENDE, $MAC Aufrufe von Mac-Werkzeugen"
fi
lauf GITHUB_ACTIONS=true bash "$SKRIPT" geheimnisse
if enthaelt "::error::Das GitHub-Secret ASC_KEY_ID fehlt"; then ok "auf GitHub zusätzlich als ::error:: oben im Lauf"; else rot "keine ::error::-Zeile"; fi

echo "== 2. Falsche Form"
pruefe_form() { # $1 = Secret, $2 = falscher Wert, $3 = erwarteter Text
  local argumente=() paar
  for paar in "${ALLE[@]}"; do
    if [ "${paar%%=*}" = "$1" ]; then argumente+=("$1=$2"); else argumente+=("$paar"); fi
  done
  lauf "${argumente[@]}" bash "$SKRIPT" geheimnisse
  if [ "$ENDE" -eq 1 ] && enthaelt "$3"; then ok "$1 falsch: Ende 1, „$3 …“"; else rot "$1 falsch: Ende $ENDE, Ausgabe: $AUSGABE"; fi
}
pruefe_form ASC_KEY_ID "ab12" "Das GitHub-Secret ASC_KEY_ID hat nicht die Form"
pruefe_form APPLE_TEAM_ID "team" "Das GitHub-Secret APPLE_TEAM_ID hat nicht die Form"
pruefe_form ASC_ISSUER_ID "keine-uuid" "Das GitHub-Secret ASC_ISSUER_ID hat nicht die Form"
pruefe_form ASC_KEY_P8 "AuthKey_$KEY_ID.p8" "Das GitHub-Secret ASC_KEY_P8 enthält keinen privaten Schlüssel"
lauf "${ALLE[@]}" bash "$SKRIPT" geheimnisse
if [ "$ENDE" -eq 0 ] && enthaelt "Alle vier Secrets sind da"; then ok "alle vier richtig: Ende 0"; else rot "alle vier richtig: Ende $ENDE, $AUSGABE"; fi
if enthaelt "$P8_KERN" || enthaelt "$KEY_ID" || enthaelt "$ISSUER" || enthaelt "$TEAM"; then rot "ein Secret-Wert steht in der Ausgabe"; else ok "kein Secret-Wert in der Ausgabe"; fi

echo "== 3. Build-Nummer"
pruefe_nummer() { # $1 = erwartet (oder FEHLER), Rest = Umgebung
  local soll=$1; shift
  lauf "$@" bash "$SKRIPT" nummer
  if [ "$soll" = FEHLER ]; then
    if [ "$ENDE" -eq 1 ] && enthaelt "FEHLER:"; then ok "nummer $* → Abbruch mit Meldung"; else rot "nummer $*: Ende $ENDE, $AUSGABE"; fi
  elif [ "$ENDE" -eq 0 ] && [ "$AUSGABE" = "$soll" ]; then ok "nummer $* → $soll"
  else rot "nummer $*: „${AUSGABE}“ statt $soll"; fi
}
pruefe_nummer 202612192305 BUILD_NUMMER=202612192305
pruefe_nummer 42.1 BUILD_NUMMER=" 42.1 "
pruefe_nummer 202701010000 BUILD_NUMMER_EINGABE=202701010000
pruefe_nummer 202612192305 BUILD_NUMMER=202612192305 BUILD_NUMMER_EINGABE=202701010000
pruefe_nummer FEHLER BUILD_NUMMER=4a
pruefe_nummer FEHLER BUILD_NUMMER_EINGABE=morgen
# Ohne Angabe: Datum und Uhrzeit UTC (yyyyMMddHHmm), nie kleiner als vor dem Aufruf; weit über den alten Codemagic-Nummern.
vorher=$(date -u +%Y%m%d%H%M)
lauf GITHUB_ENV="$TMP/github_env" bash "$SKRIPT" nummer
if [ "$ENDE" -eq 0 ] && printf '%s' "$AUSGABE" | grep -Eq '^20[0-9]{10}$' && [ "$AUSGABE" -ge "$vorher" ]; then
  ok "ohne Angabe: Datum und Uhrzeit ($AUSGABE)"
else
  rot "ohne Angabe: „${AUSGABE}“ (Ende $ENDE), erwartet yyyyMMddHHmm ab $vorher"
fi
if [ -f "$TMP/github_env" ] && [ "$(cat "$TMP/github_env")" = "BUILD_NUMMER=$AUSGABE" ]; then
  ok "Nummer über GITHUB_ENV an die späteren Schritte"
else
  rot "GITHUB_ENV: „$(cat "$TMP/github_env" 2>/dev/null)“"
fi

echo "== 4. Schlüssel-Datei"
PFAD="$TMP/home/private_keys/AuthKey_$KEY_ID.p8"
lauf "${ALLE[@]}" ASC_KEY_P8="$(printf '%s\r\n' "-----BEGIN PRIVATE KEY-----" "$P8_KERN" "-----END PRIVATE KEY-----")" bash "$SKRIPT" schluessel
if [ "$ENDE" -eq 0 ] && [ -f "$PFAD" ] && [ "$(cat "$PFAD")" = "$P8" ]; then ok "AuthKey_<Key-ID>.p8 in ~/private_keys, Inhalt gleich, ohne CR"; else rot "Schlüssel-Datei: Ende $ENDE, $AUSGABE"; fi
case "$(uname -s)" in
  MINGW*|MSYS*|CYGWIN*) ok "Rechte 600 (unter Windows nicht prüfbar, am Mac im GitHub-Lauf)" ;;
  *) if ls -l "$PFAD" | grep -q '^-rw-------'; then ok "Rechte 600"; else rot "Rechte: $(ls -l "$PFAD")"; fi ;;
esac
lauf ASC_KEY_ID="$KEY_ID" bash "$SKRIPT" aufraeumen
if [ "$ENDE" -eq 0 ] && [ ! -e "$PFAD" ]; then ok "aufraeumen löscht die Schlüssel-Datei"; else rot "aufraeumen: $AUSGABE"; fi

echo "== 5. Ganzer Ablauf mit Attrappen"
: > "$AUFRUFE"
lauf "${ALLE[@]}" BUILD_NUMMER=23 bash "$SKRIPT" alles
if [ "$ENDE" -eq 0 ]; then ok "alles: Ende 0"; else rot "alles: Ende $ENDE"; printf '%s\n' "$AUSGABE" | tail -n 30; fi
REIHE=$(grep -o -E '^(xcodegen generate|xcodebuild .* archive$|xcodebuild -exportArchive|xcrun altool --upload-app)' "$AUFRUFE" \
  | sed -E 's/^xcodebuild .* archive$/archive/' | tr '\n' '|')
if [ "$REIHE" = "xcodegen generate|archive|xcodebuild -exportArchive|xcrun altool --upload-app|" ]; then
  ok "Reihenfolge: XcodeGen → Archiv → Export → Hochladen"
else
  rot "Reihenfolge: $REIHE"
fi
ARCHIV_ZEILE=$(grep -E '^xcodebuild .* archive$' "$AUFRUFE" | head -n 1)
for teil in "-configuration Release" "-destination generic/platform=iOS" "-allowProvisioningUpdates" \
    "-authenticationKeyPath $PFAD" "-authenticationKeyID $KEY_ID" "-authenticationKeyIssuerID $ISSUER" \
    "DEVELOPMENT_TEAM=$TEAM" "CODE_SIGN_STYLE=Automatic" "CURRENT_PROJECT_VERSION=23"; do
  if printf '%s' "$ARCHIV_ZEILE" | grep -F -q -- "$teil"; then ok "Archiv mit $teil"; else rot "Archiv ohne $teil: $ARCHIV_ZEILE"; fi
done
if printf '%s' "$ARCHIV_ZEILE" | grep -F -q "CODE_SIGNING_ALLOWED=NO"; then rot "signiertes Archiv mit CODE_SIGNING_ALLOWED=NO"; else ok "signiertes Archiv ohne CODE_SIGNING_ALLOWED=NO"; fi
if enthaelt "ARCHIV_PRUEFUNG fertig: signiert, alles ok" && enthaelt "ARCHIV_PRUEFUNG ok CFBundleVersion = 23"; then
  ok "Archiv-Prüfung läuft (Build-Nummer 23 in der Info.plist)"
else
  rot "Archiv-Prüfung: $(printf '%s' "$AUSGABE" | grep ARCHIV_PRUEFUNG)"
fi
EXPORT_ZEILE=$(grep '^xcodebuild -exportArchive' "$AUFRUFE" | head -n 1)
for teil in "-allowProvisioningUpdates" "-authenticationKeyPath $PFAD" "-authenticationKeyID $KEY_ID" "-authenticationKeyIssuerID $ISSUER"; do
  if printf '%s' "$EXPORT_ZEILE" | grep -F -q -- "$teil"; then ok "Export mit $teil"; else rot "Export ohne $teil"; fi
done
OPTIONEN=$(grep '^EXPORT_OPTIONEN' "$AUFRUFE" | head -n 1)
for teil in "<key>method</key><string>app-store-connect</string>" "<key>signingStyle</key><string>automatic</string>" \
    "<key>teamID</key><string>$TEAM</string>" "<key>manageAppVersionAndBuildNumber</key><false/>"; do
  if printf '%s' "$OPTIONEN" | grep -F -q -- "$teil"; then ok "Export-Einstellung $teil"; else rot "Export-Einstellung fehlt: $teil"; fi
done
HOCH=$(grep '^xcrun altool' "$AUFRUFE" | head -n 1)
for teil in "--type ios" "--apiKey $KEY_ID" "--apiIssuer $ISSUER" "OwnView.ipa"; do
  if printf '%s' "$HOCH" | grep -F -q -- "$teil"; then ok "Hochladen mit $teil"; else rot "Hochladen ohne $teil"; fi
done
if [ ! -e "$PFAD" ] && [ ! -e "$TMP/bau/ExportOptions.plist" ]; then ok "nach „alles“: keine Schlüssel-Datei, keine Export-Einstellungen"; else rot "nach „alles“ liegt noch etwas herum"; fi
if enthaelt "$P8_KERN"; then rot "Schlüssel-Inhalt in der Ausgabe"; else ok "Schlüssel-Inhalt nie in der Ausgabe"; fi

echo "== 6. Workflow-Datei"
YML=nativ/app/ci/testflight.yml
if grep -q '^  workflow_dispatch:' "$YML" && ! grep -E -q '^  (push|pull_request|pull_request_target|schedule):' "$YML"; then
  ok "nur von Hand zu starten (workflow_dispatch)"
else
  rot "Auslöser in $YML: nicht nur workflow_dispatch"
fi
for name in ASC_KEY_ID ASC_ISSUER_ID ASC_KEY_P8 APPLE_TEAM_ID; do
  if grep -F -q "\${{ secrets.$name }}" "$YML"; then ok "Secret $name im Workflow"; else rot "Secret $name fehlt im Workflow"; fi
done
if grep -n 'testflight.sh geheimnisse' "$YML" | head -n 1 | grep -q . && \
   [ "$(grep -n 'testflight.sh geheimnisse' "$YML" | head -n 1 | cut -d: -f1)" -lt "$(grep -n 'runs-on: macos' "$YML" | head -n 1 | cut -d: -f1)" ]; then
  ok "Secrets werden vor dem Mac-Teil geprüft"
else
  rot "Secrets-Prüfung steht nicht vor dem Mac-Teil"
fi
if grep -q 'BUILD_NUMMER_EINGABE: \${{ inputs.build_nummer }}' "$YML" && ! grep -q '^ *BUILD_NUMMER:' "$YML"; then
  ok "Eingabe als BUILD_NUMMER_EINGABE (BUILD_NUMMER kommt aus dem Schritt „nummer“ über GITHUB_ENV)"
else
  rot "Workflow: Eingabe nicht als BUILD_NUMMER_EINGABE oder BUILD_NUMMER fest im env (überdeckt GITHUB_ENV)"
fi
if grep -q 'upload-artifact' "$YML"; then rot "Workflow lädt ein Artefakt hoch (öffentliches Repo)"; else ok "kein Artefakt (öffentliches Repo)"; fi

echo
if [ "$ROT" -eq 0 ]; then
  echo "testflight_test: grün ($GRUEN Prüfungen)"
  exit 0
fi
echo "testflight_test: ROT ($ROT von $((ROT + GRUEN)) Prüfungen)"
exit 1
