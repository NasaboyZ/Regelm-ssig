# Android-Freigabe · Stand 26. Dezember 2026

**Entscheid: Vorbereitung für Internal Testing.** Für einen Produktionsentscheid fehlen ein signiertes Android-Artefakt mit erfolgreichem Gerätelauf, der physische Kameraversuch und die Freigaben des Anbieters. Es wurde kein Play-Release hochgeladen.

## Prüfstand

| Bereich der Checkliste | Beleg dieses Stands | Noch zu prüfen |
|---|---|---|
| 1 · Start und Stabilität | Ein produktiver Einstieg. Widgettests decken Start, Onboarding, leere Daten, Navigation und Fehlerzustände ab. Der Linux-Workflow installiert das Release-APK auf einem frischen Emulator, startet es offline zweimal und holt es aus dem Hintergrund. | CI-Gerätelauf, sichtbare Bedienbarkeit im Release, vollständiger Geräteneustart und Erhalt eines zuvor gespeicherten Eintrags nach Prozessende. |
| 2 · Codepflege | Analyzer ohne Meldungen. Demo-Hilfen nur in Tests. Tagesleiste, Messwert-Eingabe, Notizen und Kalenderdialoge aus den grossen Views ausgelagert. Keine offenen TODOs in lib/ und im Go-Modul festgestellt. Kameraabbau, Timer und verspätete Callbacks sind Gegenstand der Widgettests. | Ein vollständiger manueller Review aller Fehlerpfade und Abhängigkeiten steht aus. |
| 3 · Flutter | Flutter 3.50.1 / Dart 3.14.0, gesperrte Abhängigkeiten, Formatprüfung, Analyzer und 112 Tests erfolgreich. Der Gerätescan sowie QR-Vorbereitung und Entschlüsselung laufen in separaten Isolates. | Android-Integration mit SQLCipher, Keystore und Rive ist im CI konfiguriert. |
| 4 · Go | Go 1.27.3, gofmt, go vet, go test, Race-Test und go mod verify bestanden. Host-FFI tatsächlich geladen und gegen Dart geprüft. | Drei Android-ABIs und 16-KB-Prüfung im erzeugten Bundle, Android-FFI im Debug-Integrationstest sowie realer Release-Transfer. Der Race-Test deckt die ausgeführten Pfade ab. |
| 5 · 365 Tage | Verschlüsselter Raster-Roundtrip, Duplikate, fehlende Chunks, umgekehrte Reihenfolge und vollständiger Datenvergleich bestanden. Zusätzliche Codec-Tests für leere Daten, zwei und fünf Jahre, Lücken, Unicode und optionale Notizen bestanden. | Zwei-Geräte-Abnahme unten. |
| 6 · Datenschutz | SQLCipher, gerätebezogene Schlüssel, AES-GCM mit frischen Nonces, Authentizitätsprüfung, Ablehnung von Klartext beim Import. Falsche Passphrase und geänderte Nutzlast getestet. Manifest schliesst Backups und Gerätemigration aus, sperrt Bildschirmaufnahmen und entfernt Internet- sowie Mikrofonberechtigung für den Release. Native Transferprotokollierung deaktiviert. | Zusammengeführtes Release-Manifest, Logcat mit synthetischen Markern, tatsächlicher Netzwerkverkehr, Recents, Neuinstallation, Backupverhalten und Löschen auf einem Gerät. Die verlinkte [Datenschutzerklärung](https://regelmaessig-webseite.vercel.app/datenschutz/) um Postanschrift und Hostingangaben vervollständigen. |
| 7 · Android | Vorgeschlagene ID ch.regelmaessig.app, Name Regelmässig, Launcher-Signet und Startgrafik. Gepinnte Flutter-Version setzt minSdk 24, compileSdk/targetSdk 36. Kamera optional, Ablehnung im Widgettest behandelt. | Paket-ID bestätigen. Signatur, Play-Kompatibilitätsbericht und Start auf einem 16-KB-Gerät prüfen. |
| 8 · Repository | Bekannte lokale Agentendatei aus Tracking genommen. Build-/Cacheverzeichnisse und übliche Secret-Dateien ignoriert. Frischer lokaler Git-Klon des Arbeitsstands enthält Schriften, Lizenzen und Rive-Dateien. | Android-Build desselben Stands nach Freischaltung der Toolchain. |
| 9 · Codemagic | Zwei YAML-Workflows, gepinnte Werkzeuge, Tests vor Build, projektweiter Versionszähler, signierte Artefakte, interner Entwurf. YAML mit aufgelösten Referenzen gelesen. | Erfolgreichen Artefaktbau mit der Signing-Identität auf dem M2 nachweisen. Der Linux-Workflow für Emulator und internen Entwurf benötigt freigeschaltetes Billing sowie das Play-Servicekonto. |
| 10 · Play Console | Name, Beschreibung, Icon, Feature Graphic, drei Screenshots und Prüferhinweise vorbereitet. | Kontoverifikation, App-Anlage, Formulare, Bewertungen, Zielgruppe, Zielländer, Supportkontakt, öffentliche Richtlinie und tatsächlicher Upload. |
| 11 · Gesundheits-App | Zweck als persönliches Tagebuch beschrieben. Für Prognosen weist die App auf die Grenzen von Kalenderberechnungen hin. | Anbieter prüft Zweckbestimmung und Werbung, Schweizer DSG und Medizinprodukterecht. Bei Angebot im EWR zusätzlich DSGVO, insbesondere Gesundheitsdaten, und MDR prüfen. Regulatorische Einstufung dokumentieren. |
| 12 · Test-Tracks | Automatischer Upload als interner Entwurf vorgesehen. | Internen Track aktivieren, Bundle über Play installieren, geschlossenen Test einrichten, Tester einladen, Rückmeldungen und Fixes dokumentieren, ggf. Produktionszugang beantragen. |
| 13 · Bedienbarkeit | Tests für schmale Displays und grössere Schrift, Navigation, Kameraablehnung, Transferfortschritt, Abbruch und Wiederholung. Drei gerenderte Ansichten visuell geprüft. | TalkBack, Android-Zurück-Geste, Kontraste, grosse Displays und Passphrase-Eingabe mit echter Tastatur prüfen. |
| 14 · Performance | Go-/Dart-Transferfunktion und Bilddecoder automatisiert geprüft. | Kalt-/Warmstart, Frametimes, RSS/PSS, Akku, längere Kameranutzung und wiederholte Transfers auf einem schwächeren Android-Gerät messen. |
| 15 · Lokaler Release | flutter clean und flutter pub get erfolgreich. APK- und AAB-Befehle ausgeführt. Beide stoppten vor Gradle mit „No Android SDK found“. | Der lokale SDK-Manager hat Plattform 36, Build-Tools und NDK wegen der ausstehenden Lizenzannahme übersprungen. Ein signiertes APK/AAB und ein erfolgreicher Codemagic-Lauf stehen aus. |

## QR-Import und Erinnerungen

Der Regressionstest bedient den Empfangsablauf mit synthetischen Daten. Der Empfänger hat eine Notiz und ein Gewicht, der Sender einen Temperaturwert, einen anderen Gewichtswert und einen Termin mit Erinnerung. Abbrechen verwirft die gesamte Übernahme. Nach erneutem Scannen und Auswahl des gesendeten Gewichts enthält der Speicher die lokale Notiz, beide Messwerte und den Termin. Der Test prüft die Übergabe des gespeicherten Bestands an die Erinnerungsplanung. Für die Geräteabnahme zusätzlich einen zukünftigen Termin mit Alarm importieren, die Benachrichtigung erlauben, die App verlassen und den beobachteten Zustellzeitpunkt protokollieren.

## Transfernachweis

Für 365 synthetische Kalendertage einschliesslich Perioden ergab der Test 38 539 Byte CBOR. Er las jedes angezeigte QR-Raster aus dem Sendebildschirm, dekodierte die Bilddaten, setzte die Pakete zusammen und verglich den entschlüsselten Snapshot einschliesslich seiner Einträge mit dem Original. Der zusätzliche Host-FFI-Test prüfte Go → Dart und Dart → Go.

| Lokaler Lauf | GZIP | Chunks | Angezeigte QR-Bilder | Max. Nutzebenen je Bild |
|---|---:|---:|---:|---:|
| Dart | 3 076 Byte | 26 | 6 | 5 |
| Go via FFI | 3 309 Byte | 28 | 6 | 5 |

**Physische Kameramessung: ausstehend.** Für jeden Versuch den gleichen synthetischen Jahresdatensatz auf Gerät A vorbereiten und über die Release-App auf Gerät B importieren. Mehrere Läufe pro Bedingung durchführen. Jeweils beide Modelle, Android-Versionen, Buildnummer, Displayhelligkeit, Raumlicht, Abstand und Bewegung festhalten. Die Dauer von Sendestart bis bestätigtem Import und die Erkennungszeit je QR-Bild getrennt messen. Original und Import vergleichen. Je Bedingung erfolgreiche Versuche / alle Versuche und Anteil unter 120 Sekunden angeben. Ein fehlgeschlagener oder abgebrochener Lauf zählt zum Nenner.

| Geräte A/B und Build | Helligkeit / Licht / Abstand / Bewegung | Dauer je QR-Bild | Dauer bis Import | Inhalt identisch | Ergebnis |
|---|---|---|---|---|---|
| Noch ohne Messung | | | | | |

## Vorgaben und Zuständigkeiten

Google verlangt für neue Smartphone-Apps und Updates API 36. Für native Komponenten gilt die 16-KB-Vorgabe. Google nennt den 1. Februar 2027 für die Sperre inkompatibler Updates. Der Workflow prüft alle mitgelieferten 64-Bit-ELF-Bibliotheken, die APK-Ausrichtung und die Bundle-Konfiguration. [Ziel-API](https://support.google.com/googleplay/android-developer/answer/11926878) · [16-KB-Unterstützung](https://developer.android.com/guide/practices/page-sizes)

Bei persönlichen Entwicklerkonten, die nach dem 13. November 2023 erstellt wurden, verlangt Google für den Zugang zur Produktion mindestens zwölf durchgehend während 14 Tagen angemeldete Tester im geschlossenen Test. Kontotyp und Teststatus sind vom Kontoinhaber zu bestätigen. [Google-Play-Testanforderungen](https://support.google.com/googleplay/android-developer/answer/14151465)

Die Health Apps Declaration und die Datenschutzinformationen richten sich nach dem tatsächlichen Funktionsumfang. Abhängig von der Zweckbestimmung können für Medizinproduktsoftware zusätzliche Angaben erforderlich sein. [Health Apps Declaration](https://support.google.com/googleplay/android-developer/answer/14738291) · [Swissmedic zur Zweckbestimmung](https://www.swissmedic.ch/dam/jcr%3Aab0d9a51-294e-4711-bb6c-32bd3437754b/bw630-30-007d-mb-medizinprodukte-software_en.3505f9e1961c3652e327cfc5a1a783c8.pdf) · [Schweizer DSG](https://www.fedlex.admin.ch/eli/cc/2022/491/de) · [DSGVO](https://eur-lex.europa.eu/eli/reg/2016/679/oj) · [EU-MDR](https://eur-lex.europa.eu/eli/reg/2017/745/oj)
