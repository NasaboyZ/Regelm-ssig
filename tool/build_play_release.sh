#!/usr/bin/env bash
set -euo pipefail
: "${CM_KEYSTORE_PATH:?}" "${CM_KEYSTORE_PASSWORD:?}" "${CM_KEY_ALIAS:?}" "${CM_KEY_PASSWORD:?}"
number=$((PROJECT_BUILD_NUMBER + 1))
flutter build apk --release --no-pub --build-number="$number"
flutter build appbundle --release --no-pub --build-number="$number"
apk=build/app/outputs/flutter-apk/app-release.apk
aab=build/app/outputs/bundle/release/app-release.aab
"$ANDROID_HOME/build-tools/36.0.0/apksigner" verify "$apk"
"$ANDROID_HOME/build-tools/36.0.0/zipalign" -c -P 16 4 "$apk"
jarsigner -verify "$aab"
keytool -printcert -jarfile "$aab" | grep 'SHA256:'
test "$(apkanalyzer manifest application-id "$apk")" = ch.regelmaessig.app
test "$(apkanalyzer manifest target-sdk "$apk")" -ge 36
permissions=$(apkanalyzer manifest permissions "$apk")
if grep -Ex 'android.permission.(INTERNET|RECORD_AUDIO)' <<<"$permissions"; then exit 1; fi
python3 tool/check_android_bundle.py "$aab"
tool=$(mktemp)
trap 'rm -f "$tool"' EXIT
curl --fail --location --retry 3 -o "$tool" https://github.com/google/bundletool/releases/download/1.18.2/bundletool-all-1.18.2.jar
echo "378b5434cd1378bef6b2bc527b8c7f0ff2584b273830335bce54d6d0813c8584  $tool" | shasum -a 256 -c -
java -jar "$tool" dump config --bundle="$aab" | grep PAGE_ALIGNMENT_16K
