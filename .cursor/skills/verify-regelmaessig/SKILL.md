---
name: verify-regelmaessig
description: Prüft Navigation, Tageseinträge und QR-Import von Regelmässig über die Flutter-Oberfläche und dokumentiert die beobachteten Ergebnisse.
---

# Regelmässig prüfen

## Launch

Im Repository `flutter pub get --enforce-lockfile` ausführen. Die Widget-Harness startet pro Test eine neue Oberfläche mit eigenem Speicher. Der Navigationstest startet die App beim Onboarding. Nach «Regelmässig starten» muss «Heute» ausgewählt sein.

## Doctor

`flutter --version` mit der Version im Build-Workflow vergleichen. Für Gerätetests zusätzlich mit `flutter devices` die ID eines dedizierten Testgeräts bestimmen. Gerätetests einzeln auf diesem Gerät ausführen.

## Drive

Den passenden Ablauf in [features/README.md](features/README.md) auswählen. Der Empfangstest startet den produktiven Transferablauf, speist dekodierte Testbilder an der Kameraschnittstelle ein und bedient den Bestätigungsdialog. Für einen Lauf mit Protokoll:

```sh
mkdir -p build/verification
flutter test --no-pub --reporter expanded test/transfer_repository_integration_test.dart > build/verification/qr-import.log 2>&1
```

## Evidence

Exitcode und die letzte Zeile von `build/verification/qr-import.log` prüfen. Der Test vergleicht nach Abbruch und nach Bestätigung den Inhalt des Speichers sowie den Aufruf der Erinnerungsplanung. Für physische Kamera, Android-Benachrichtigungen und Installation aus Play das Geräteprotokoll in `docs/google-play/freigabe.md` mit synthetischen Daten ausfüllen.

## Cleanup

Der Testprozess schliesst die Oberfläche und verwirft seinen In-Memory-Speicher. Das Protokoll liegt danach weiterhin in `build/verification/`. Bei Geräteprüfungen nur die für den Versuch erzeugte Testinstanz beenden.
