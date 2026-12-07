#!/usr/bin/env bash
# Fetches the project's binary files (launcher icons, gradle wrapper jar,
# bundled images) from the project's public Supabase Storage bucket.
# They are kept out of git because the push channel is text-only.
set -euo pipefail
BASE="https://lyrzwgzbofuywtbedlnx.supabase.co/storage/v1/object/public/lamma/flutter-assets"
fetch() {
  mkdir -p "$(dirname "$1")"
  curl -fsSL "$BASE/$1" -o "$1"
  echo "fetched $1"
}
fetch android/gradle/wrapper/gradle-wrapper.jar
fetch android/app/src/main/res/mipmap-mdpi/ic_launcher.png
fetch android/app/src/main/res/mipmap-hdpi/ic_launcher.png
fetch android/app/src/main/res/mipmap-xhdpi/ic_launcher.png
fetch android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png
fetch android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png
fetch assets/images/family.jpg
fetch assets/images/hero-art.jpg
fetch assets/images/host.jpg
fetch assets/images/host-toon.png
fetch assets/images/host-body.png
fetch assets/images/host-hand.png
fetch assets/sfx/click.wav
fetch assets/sfx/correct.wav
fetch assets/sfx/wrong.wav
fetch assets/sfx/drumroll.wav
fetch assets/sfx/cheer.wav
