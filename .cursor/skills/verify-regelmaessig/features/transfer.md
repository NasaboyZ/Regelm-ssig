# QR-Import

## Sub-features

Scannen, Passphrase, Übernahme, Konfliktentscheidung und Erinnerungen.

## How to get to it (user POV)

Datenübertragung öffnen, «Weiter» und «Daten empfangen» wählen. Den erkannten Import bestätigen, einen Konflikt abbrechen und nach erneutem Scannen den empfangenen Wert wählen.

## Driving it with Flutter

`flutter test --no-pub --reporter expanded test/transfer_repository_integration_test.dart`

## Gotchas

Die Testkamera liefert Pakete aus gerenderten QR-Bildern. Berechtigungsdialog, optische Erkennung im Raum und tatsächliche Zustellung der Erinnerung auf zwei Geräten prüfen.
