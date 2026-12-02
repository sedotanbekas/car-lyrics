#!/usr/bin/env bash
# Membungkus CarLyrics.app hasil build tanpa tanda tangan menjadi CarLyrics.ipa siap sideload.
# Entitlements (App Group) ditanam dengan ldid supaya AltStore/Sideloadly tahu App Group
# yang diminta; tanda tangan sebenarnya dibuat AltStore memakai Apple ID gratis pengguna.
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
APP="$ROOT/build/Build/Products/Release-iphoneos/CarLyrics.app"
WIDGET="$APP/PlugIns/LyricsWidget.appex"
APP_ENTITLEMENTS="$ROOT/Config/CarLyrics.entitlements"
WIDGET_ENTITLEMENTS="$ROOT/Config/LyricsWidget.entitlements"
OUT_DIR="$ROOT/build/ipa"
IPA="$ROOT/build/CarLyrics.ipa"

fail() {
  echo "ERROR: $*" >&2
  exit 1
}

[[ -d "$APP" ]] || fail "App tidak ditemukan: $APP"
[[ -d "$WIDGET" ]] || fail "Widget extension tidak ada di dalam app: $WIDGET"
command -v ldid >/dev/null || fail "ldid tidak terpasang (brew install ldid)"

APP_GROUP="$(/usr/libexec/PlistBuddy -c 'Print :com.apple.security.application-groups:0' "$APP_ENTITLEMENTS")"
[[ -n "$APP_GROUP" ]] || fail "App Group tidak ditemukan di $APP_ENTITLEMENTS"

# Extension dulu, baru app induknya.
ldid -S"$WIDGET_ENTITLEMENTS" "$WIDGET/LyricsWidget"
ldid -S"$APP_ENTITLEMENTS" "$APP/CarLyrics"

for binary in "$WIDGET/LyricsWidget" "$APP/CarLyrics"; do
  entitlements="$(ldid -e "$binary")"
  echo "Entitlements $(basename "$binary"):"
  echo "$entitlements"
  grep -qF "$APP_GROUP" <<<"$entitlements" || fail "App Group $APP_GROUP tidak tertanam di $binary"
done

rm -rf "$OUT_DIR" "$IPA"
mkdir -p "$OUT_DIR/Payload"
cp -R "$APP" "$OUT_DIR/Payload/"
(cd "$OUT_DIR" && zip -qry "$IPA" Payload)

echo "IPA siap: $IPA ($(du -h "$IPA" | cut -f1))"
