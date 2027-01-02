# Regelmässig

Eine mobile App, die besonders schützenswerte Gesundheitsdaten sicher von einem
Smartphone auf ein anderes überträgt — direkt von Gerät zu Gerät über einen
farbigen Multi-Layer-QR-Code, ohne Server, ohne Cloud, ohne Konto.

> Status: in Entwicklung. Diese App entsteht im Rahmen einer Bachelorarbeit und
> ist noch nicht fertiggestellt.

## Was die App ist

Eine visuelle High-Level-Übersicht der App gibt es in der
[App-Übersicht](docs/app_uebersicht.md).

Eine datenschutzfreundliche App zum Erfassen und Übertragen sensibler
Gesundheitsdaten. Die Daten bleiben lokal auf dem Gerät und verlassen es nur
verschlüsselt. Für den Wechsel auf ein neues Gerät werden sie optisch übertragen,
also von Bildschirm zu Kamera, über einen farbigen Code, der mehrere Datenebenen
in einem einzigen Bild bündelt.

## Warum sie wichtig ist

Gesundheitsdaten gehören zu den sensibelsten Daten überhaupt. Wer sie erfasst,
sollte selbst die Kontrolle darüber behalten und nicht darauf angewiesen sein,
sie einem fremden Server oder einer Cloud anzuvertrauen. Diese App stellt die
Datenhoheit der Nutzenden in den Mittelpunkt.

## Welches Problem sie löst

Bei sensiblen Gesundheitsdaten steht man vor einem Zielkonflikt. Werden die Daten
zentral auf einem Server gespeichert, ist der Wechsel des Geräts einfach, doch
die gebündelten Daten sind ein attraktives Angriffsziel. Werden sie nur lokal
gespeichert, behält man die volle Kontrolle, doch der Umzug auf ein neues Gerät
wird umständlich.

Die App speichert die Daten lokal verschlüsselt. Beim Gerätewechsel überträgt
sie die Daten direkt über QR-Codes, ohne Server oder Cloud.

## Entwicklung: verschlüsselte Tageserfassung

Tageserfassung und QR-Import speichern in derselben lokalen SQLCipher-Datenbank.
Beim ersten Start erzeugt die App eigene Schlüssel für die Datenbank und für
die AES-GCM-verschlüsselten Einträge. Android schützt das Schlüsselmaterial
über Flutter Secure Storage und den Android Keystore. Die Migration aus der
früheren Labordatenbank mit öffentlichen Testschlüsseln ist auf Debug-Builds beschränkt.

## Lokal starten und prüfen

Flutter 3.50.1, Dart 3.14.0, Go 1.27.3 und Java 21 verwenden. Android
benötigt SDK 36, Build-Tools 36.0.0 und das NDK 28.2.13676358. Die
Gradle-Integration baut die Go-Bibliothek für arm64-v8a, armeabi-v7a und
x86_64 auf Linux oder macOS. Der einzige App-Einstieg ist `lib/main.dart`. Für Gerätebefehle `DEVICE_ID` auf die von `flutter devices` ausgegebene ID setzen.

```sh
flutter clean
flutter pub get --enforce-lockfile
flutter devices
flutter run -d "${DEVICE_ID}"
dart format --output=none --set-exit-if-changed .
flutter analyze
flutter test
(cd native/transferengine && test -z "$(gofmt -l .)" && go mod verify && go vet ./... && go test ./... && go test -race ./...)
flutter test integration_test/sqlcipher_tracking_storage_test.dart -d "${DEVICE_ID}"
flutter build apk --release
flutter build appbundle --release
```

`flutter run -d "${DEVICE_ID}"` startet den Debug-Build mit Dev-Banner.
`flutter run --release -d "${DEVICE_ID}"` startet den Release-Build.
Auf dem iPhone verwendet Flutter für Debug-Sitzungen Xcode. Falls die App
das Dev-Banner zeigt und Flutter bei der Suche nach dem Dart VM Service wartet,
kann sich ein zweites Terminal über USB verbinden. Dazu die aktuelle
Dart-VM-Service-URL aus der Xcode-Debugkonsole übernehmen:

```sh
flutter attach -d "${DEVICE_ID}" --debug-url "${VM_SERVICE_URL}"
```

Für lokale Android-Release-APKs verwendet Gradle den Debug-Schlüssel, wenn
kein Upload-Keystore konfiguriert ist. Für das Play-App-Bundle werden die
vier Signing-Variablen aus dem nächsten Abschnitt benötigt.

## Codemagic und Google Play

1. Repository mit Codemagic verbinden. Die Workflows stehen in [codemagic.yaml](codemagic.yaml).
2. Unter Team settings → Code signing identities → Android keystores den **Upload-Keystore**
   unter dem Referenznamen `regelmaessig_upload` hinterlegen und sicher sichern. Codemagic
   stellt `CM_KEYSTORE_PATH`, `CM_KEYSTORE_PASSWORD`, `CM_KEY_ALIAS`
   und `CM_KEY_PASSWORD` bereit. Lokal dieselben Variablen verwenden.
3. Für den ersten Upload `android-bundle` auf dem Mac mini M2 starten. Dieser Workflow baut und prüft die Artefakte. Die Android-Emulatortests laufen im separaten Linux-Workflow `native-android`. Nach erfolgreicher Prüfung unter
   Artifacts die signierte AAB herunterladen, die App mit der Paket-ID
   `ch.regelmaessig.app` in der Play Console anlegen, Play App Signing einrichten
   und die erste AAB manuell für den internen Test hochladen. Die Paket-ID vor
   diesem Schritt bestätigen. Android behandelt die frühere Beispiel-ID als separate App.
4. Für weitere Uploads die Google Play Android Developer API aktivieren.
   Dem Servicekonto Zugriff auf die App und deren Test-Releases geben.
   Den JSON-Inhalt in der Codemagic-Gruppe `google_play` als geheime Variable
   `GCLOUD_SERVICE_ACCOUNT_CREDENTIALS` hinterlegen. `native-android` erzeugt
   einen **Entwurf im internen Track**. Den Rollout an Tester in der Console freigeben.
5. Beide Workflows verwenden den projektweiten Codemagic-Zähler plus eins.
   Uploads aus demselben Codemagic-Projekt in Build-Reihenfolge ausführen.
   Bei einem Projektwechsel den Zähler über den höchsten bereits verwendeten
   Play-VersionCode setzen.

[Codemagic-Signierung](https://docs.codemagic.io/yaml-code-signing/signing-android/) ·
[Google-Play-Veröffentlichung](https://docs.codemagic.io/yaml-publishing/google-play/)

## Transfer und Abnahme

Senden erstellt eine verschlüsselte Folge farbiger QR-Codes. Auf dem Empfangsgerät
die Folge scannen, dieselbe Passphrase eingeben und die Übernahme bestätigen.
Der automatisierte Jahrestest prüft die angezeigten Raster mit dem Bilddecoder.
Kontrollierte Versuche mit physischen Kameras sind separat zu protokollieren.

[Android-Freigabe und Prüfstand](docs/google-play/freigabe.md) ·
[Store-Texte und Medien](docs/google-play/store.md) ·
[Datenschutzerklärung zur Vervollständigung](docs/google-play/datenschutz.md)

## Open Source

Der Quellcode dieses Projekts ist offen und einsehbar. Er darf im Rahmen der
angegebenen Lizenz genutzt und weiterentwickelt werden.

Lizenz: MIT
