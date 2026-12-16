#!/bin/sh
# Xcode Cloud ruft dieses Skript nach dem Klonen auf (Ordner ci_scripts muss neben OwnView.xcodeproj liegen).
# Das eingecheckte OwnView.xcodeproj ist nur ein Platzhalter, damit Xcode Cloud das Projekt findet.
# Hier wird es jedes Mal frisch aus project.yml erzeugt, damit neue Dateien und Seiten nie einen Mac brauchen.
set -eu
bash "$CI_PRIMARY_REPOSITORY_PATH/nativ/app/ci.sh" projekt
