#!/usr/bin/env bash
# Update version.json and index.html from an APK. Stops on the first failed check and leaves the site files unchanged.
# Usage: update-site.sh <apk> <tag> <release-date YYYY-MM-DD>
set -euo pipefail
APK="$1"; TAG="$2"; DATE="$3"
URL="https://github.com/danhbuidcn/social_housing_site/releases/latest/download/hosonoxh.apk"
AAPT2="${AAPT2:-$(ls -d "${ANDROID_HOME:-/usr/local/lib/android/sdk}"/build-tools/*/aapt2 2>/dev/null | sort -V | tail -n1)}"
[ -x "$AAPT2" ] || { echo "aapt2 not found"; exit 1; }
[ -s "$APK" ] || { echo "apk missing or empty: $APK"; exit 1; }
DUMP="$("$AAPT2" dump badging "$APK")"
BADGE="$(grep -m1 '^package:' <<<"$DUMP")"
VERSION="$(sed -n "s/.*versionName='\([^']*\)'.*/\1/p" <<<"$BADGE")"
CODE="$(sed -n "s/.*versionCode='\([0-9]*\)'.*/\1/p" <<<"$BADGE")"
[[ "$VERSION" =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "bad versionName: '$VERSION'"; exit 1; }
[[ "$CODE" =~ ^[0-9]+$ ]] || { echo "bad versionCode: '$CODE'"; exit 1; }
[ "$TAG" = "v$VERSION" ] || { echo "tag $TAG does not match versionName $VERSION"; exit 1; }
[[ "$DATE" =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] || { echo "bad date: $DATE"; exit 1; }
BYTES="$(stat -c %s "$APK")"
SIZE="$(awk -v b="$BYTES" 'BEGIN{printf "%.1f", b/1048576}' | tr . ,)"
DMY="${DATE:8:2}/${DATE:5:2}/${DATE:0:4}"
grep -q 'Tải Hồ sơ NOXH [0-9.]* cho Android</a> ([0-9,]* MB)</p>' index.html || { echo "index.html: download line not found"; exit 1; }
grep -q 'Ngày phát hành: [0-9/]*</p>' index.html || { echo "index.html: date line not found"; exit 1; }
sed -i \
  -e "s|Tải Hồ sơ NOXH [0-9.]* cho Android</a> ([0-9,]* MB)</p>|Tải Hồ sơ NOXH $VERSION cho Android</a> ($SIZE MB)</p>|" \
  -e "s|Ngày phát hành: [0-9/]*</p>|Ngày phát hành: $DMY</p>|" index.html
printf '{"version":"%s","versionCode":%s,"url":"%s"}\n' "$VERSION" "$CODE" "$URL" > version.json
echo "updated to $VERSION ($CODE), $SIZE MB, $DMY"
