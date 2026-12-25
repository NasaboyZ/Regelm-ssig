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

Diese App verbindet beide Vorteile. Die Daten bleiben jederzeit lokal und
verschlüsselt, und trotzdem lassen sie sich einfach auf ein neues Gerät
übertragen, ohne dass sie je einen Server oder eine Cloud berühren.

## Entwicklung: verschlüsselte Tageserfassung

Der normale Entwicklungsstart speichert Tageserfassungen in einer verschlüsselten
SQLCipher-Datenbank mit zusätzlich AES-256-GCM-verschlüsselten Datensätzen.
Bis zur produktiven Schlüsselverwaltung sind dafür zwei öffentliche Testschlüssel
hinterlegt; ausschliesslich erfundene Testdaten verwenden.
Startbefehle, Datenbankkontrolle und Tests stehen in der
[Anleitung zur SQLCipher-Speicherung](docs/entwicklung/sqlcipher_speicherung.md).

## Lokal starten

Getestet mit Flutter 3.50.1, Dart 3.14.0 und Go 1.27.3. Für den
iOS-Simulator werden Xcode, eine installierte iOS-Runtime und CocoaPods
benötigt. Im Projektverzeichnis ausführen, auf diesem Mac mit dem
vorhandenen Simulator „iPhone 17“:

```sh
flutter pub get
xcrun simctl bootstatus "iPhone 17" -b
flutter run --debug -d "iPhone 17" -t lib/main.dart
```

Für die separate Zyklus-Demo die normale Sitzung mit `q` beenden und starten:

```sh
flutter run --debug -d "iPhone 17" -t lib/main_cycle_demo.dart
```

Die Demo erzeugt beim Start ein Jahr Beispieldaten im Arbeitsspeicher.
Für Android einen Emulator mit installiertem Android SDK starten. Mit
`flutter devices` seine ID ermitteln und anstelle von `"iPhone 17"`
einsetzen. Für den lokalen macOS-Start `-d macos` verwenden.

## Transfer prüfen

Im Menü „Datenübertragung“ auf einem Gerät „Daten senden“ und auf dem
anderen „Daten empfangen“ wählen. Auf beiden Geräten dieselbe geheime
Passphrase eingeben. Der Sender zeigt eine wiederkehrende Folge farbiger
QR-Codes. Das zweite Gerät übernimmt die entschlüsselten Daten nach
vollständigem Empfang und Bestätigung. Für die lokale Datenbank des
Entwicklungsbuilds gelten die oben beschriebenen öffentlichen Testschlüssel.

```sh
flutter analyze
flutter test
flutter test test/year_transfer_test.dart
(cd native/transferengine && gofmt -l . && go vet ./... && go test ./...)
```

Der Jahrestest füllt jeden Kalendertag von 2026 mit synthetischen Daten,
liest die zeitgesteuerte Rasterfolge aus dem Sendebildschirm und vergleicht
die rekonstruierten Daten einschliesslich Perioden mit dem Original.
Die Kameraoptik lässt sich nur mit zwei physischen Geräten beurteilen.

Ohne eingebundene native Bibliothek nutzt die App den Dart-Codec und
-Renderer. Für denselben Test auf macOS mit Go-FFI:

```sh
./native/transferengine/scripts/build_native.sh host /tmp/regelmaessig-native
flutter test --dart-define=TRANSFER_ENGINE_LIBRARY=/tmp/regelmaessig-native/libregelmaessig_transfer.dylib test/year_transfer_test.dart
```

Der Test verlangt bei gesetztem Bibliothekspfad beide Go-Komponenten und
prüft zusätzlich den Austausch verschlüsselter Chunks zwischen Go und Dart.

## Assets und Android-Build

Die Laufzeit-Schriften samt Lizenzen in `assets/fonts/` und die beiden
Rive-Dateien in `assets/rive/` gehören zum Repository. Ein frischer Checkout
enthält alle deklarierten Flutter-Assets. Auch das zitierte Paper und die
fünf in der Projektübersicht verwendeten Screenshots sind versioniert.
Zusätzliche Bildentwürfe können lokal unter `assets/screens/` liegen.

Codemagic baut das Flutter-App-Bundle mit `codemagic.yaml`. Vor dem ersten
Store-Build müssen die registrierte Play-Paket-ID in Gradle und Codemagic,
die Keystore-Referenz und die Gruppe `google_play` mit dem Servicekonto
zum Play-Projekt passen. Die lokale Datenbank des Releasebuilds benötigt
vor einer Veröffentlichung eine produktive Schlüsselverwaltung.
[Android-Signierung in Codemagic](https://docs.codemagic.io/yaml-code-signing/signing-android/)

## Open Source

Der Quellcode dieses Projekts ist offen und einsehbar. Er darf im Rahmen der
angegebenen Lizenz genutzt und weiterentwickelt werden.

Lizenz: MIT
