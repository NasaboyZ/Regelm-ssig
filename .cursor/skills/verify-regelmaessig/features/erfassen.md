# Tag erfassen

## Sub-features

Tagesübersicht, Messwerte, Termine und Speichern beim Verlassen.

## How to get to it (user POV)

Über «Heute» einen Tag öffnen, einen Termin eintragen und speichern.

## Driving it with Flutter

`flutter test --no-pub --reporter expanded test/record_test.dart`

## Gotchas

Die Tests verwenden synthetische Tage und eine lokale Speicherattrappe. Der Neustart mit SQLCipher benötigt einen separaten Gerätetest.
