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
manifest_value() {
  java -jar "$tool" dump manifest --bundle="$aab" --xpath="/manifest/@$1"
}
package=$(manifest_value package)
version=$(manifest_value android:versionName)
code=$(manifest_value android:versionCode)
test "$package" = ch.regelmaessig.app
test "$version" = "$(apkanalyzer manifest version-name "$apk")"
test "$code" = "$number"
fingerprint() {
  awk '/SHA256:/ && !seen++ {print $2}'
}
expected=$(keytool -J-Duser.language=en -list -v -keystore "$CM_KEYSTORE_PATH" -storepass:env CM_KEYSTORE_PASSWORD -alias "$CM_KEY_ALIAS" | fingerprint)
actual=$(keytool -J-Duser.language=en -printcert -jarfile "$aab" | fingerprint)
test -n "$expected"
test "$actual" = "$expected"
printf 'Verified %s: %s %s (%s), upload certificate SHA-256 %s\n' "$aab" "$package" "$version" "$code" "$actual"
