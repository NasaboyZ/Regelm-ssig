# Transferarchitektur: Flutter, Go und Material 3

**Stand:** 22. November 2026  
**Ziel:** schneller, testbarer und offline-konformer Transfer ohne unnötige
Verantwortungsvermischung

## 1. Architekturprinzip

Die App besteht aus zwei technischen Bereichen:

1. Flutter besitzt die Anwendung, die Plattform und die Benutzerinteraktion.
2. Go besitzt die rechenintensive Transferengine.

Die Grenze ist eine bewusst kleine FFI-Schnittstelle. Go erhält nur
flüchtige Bytes und Konfigurationswerte und gibt flüchtige Ergebnisse zurück.
Go erhält keinen Zugriff auf Datenbank, Kamera, Benutzerkonto oder Netzwerk.

![Transferarchitektur mit Flutter, Go und optischem Kanal](diagramme/transfer-architektur.svg)

Die editierbare Diagrammquelle liegt in
[`diagramme/transfer-architektur.mmd`](diagramme/transfer-architektur.mmd).

## 2. Ist-Zustand im Repository

### Flutter

Flutter besitzt aktuell:

- `TrackingSnapshot` und die Domainmodelle;
- `TrackingRepository`;
- `TrackingStorage` und SQLCipher;
- `TransferView`;
- Send- und Empfangs-ViewModels;
- Kamera-Lifecycle;
- MLQR-Dekodierung;
- Chunk-Akkumulation;
- Merge und Speicherung des eingehenden Snapshots.

Der normale Entwicklungsstart erzeugt über `MlqrTransferService` und
`GoTransferCodec.tryLoad()` entweder die native Go-Engine oder den Dart-
Fallback. Der aktuelle UI-Pfad verwendet für reale Transfers noch die
unverschlüsselte Entwicklungsfunktion. Das ist ein bewusst dokumentierter
offener Sicherheitsbefund, kein gewünschter Releasezustand.

### Go

Go besitzt aktuell:

- GZIP-Kompression und Dekompression;
- PBKDF2-basierte Passphrasenableitung;
- AES-GCM-Ver- und Entschlüsselung;
- RGT1-Chunkserialisierung;
- MLQR-Encoding und Rastererzeugung;
- C-ABI-Bridge für Flutter;
- strukturierte Laufzeitlogs ohne Payload-Inhalt.

Die aktuelle Go-API übergibt noch eine Passphrase über FFI. Für den geplanten
passphraselosen Transfer wird diese Schnittstelle auf einen ephemeren
Sitzungsschlüssel beziehungsweise einen klar definierten Handshake-Kontext
umgestellt. Eine Passphrase darf nicht als dauerhafter Ersatz für Pairing
beibehalten werden.

## 3. Ziel-Datenfluss

```text
Flutter: Repository/Snapshot
    │
    ├─ lokale Biometrie oder OS-Gerätecode
    ├─ Pairing-State und Sicherheitscode
    └─ kanonische Payloadbytes
            │
            ▼
Go: Kompression → ECDH/HKDF → AES-GCM → Chunking
            │
            ▼
Flutter: MLQR-Anzeige
            │
            ▼ Bildschirm → Kamera
            │
Flutter: Kameraframe → MLQR-Dekodierung → Chunks
            │
            ▼
Go: Chunkprüfung → AES-GCM → Dekompression
            │
            ▼
Flutter: Snapshotvalidierung → Merge → SQLCipher-Commit
```

## 4. Verantwortlichkeiten von Flutter

### 4.1 UI und Material 3

Flutter verwendet Material 3 als visuelle und semantische Grundlage. Die
Material-3-Dokumentation unter [m3.material.io](https://m3.material.io/) und
der Material-3-MCP dienen als Referenz für:

- `Scaffold` und `AppBar`;
- `AlertDialog` für Sicherheits- und Abbruchbestätigungen;
- `FilledButton` für die primäre Freigabe;
- `OutlinedButton` für Abbruch und sekundäre Aktionen;
- `LinearProgressIndicator` für den Transferfortschritt;
- `Card`, `ListTile` und `ExpansionTile` für erklärende Transferinformationen;
- `SnackBar` für kurze Ergebnis- und Fehlerhinweise;
- semantische Labels für Sicherheitscode, QR-Fläche und Status.

Der MCP wird ausschließlich als Entwicklungs- und Designreferenz eingesetzt.
Er wird nicht als Runtime-Abhängigkeit in die Flutter-App aufgenommen. Die
Views bleiben dünn und enthalten keine Kryptografie, Datenbankabfragen oder
aufwendige Berechnungen.

### 4.2 Plattform und Anwendung

Flutter bleibt zuständig für:

- Biometrie und OS-Gerätecode über die Plattform-API;
- Kamera-Berechtigungen und Kamera-Lifecycle;
- Bildaufnahme und MLQR-Dekodierung;
- Session-Zustände `idle`, `pairing`, `awaitingConfirmation`, `receiving`,
  `verifying`, `committing`, `success` und `error`;
- Timeout, Abbruch und Wiederholung;
- `TrackingSnapshot`;
- Repository und SQLCipher;
- atomaren Import nach vollständiger Verifikation;
- Navigation und Material-3-Feedback.

### 4.3 Was Flutter nicht tun soll

- keine SQL-Abfragen in Widgets;
- keine Kryptografie in Views;
- kein JSON-/CBOR-Parsing im Build-Methodenpfad;
- kein FFI-Aufruf pro QR-Modul oder pro Chunk;
- kein synchrones Bilddekodieren auf dem UI-Isolate;
- keine Gesundheitsdaten in Logs, Fehlertexten oder Snackbars;
- kein Netzwerk, Bluetooth oder Cloud-Fallback.

## 5. Verantwortlichkeiten von Go

Go bleibt eine lokale, eingebettete Rechenengine. Der Go-Code unter
`native/transferengine` soll folgende Aufgaben übernehmen:

### 5.1 Transferdaten

- GZIP-Kompression und Dekompression;
- AES-256-GCM-Ver- und Entschlüsselung;
- HKDF-SHA-256;
- ECDH-Schlüsseloperationen, sofern sie nicht bewusst in der Plattform-
  Keystore-Schicht verbleiben;
- Chunking und RGT1-Serialisierung;
- Größenlimits und Protokollvalidierung;
- Schutz vor übergroßen Dekompressionsdaten.

### 5.2 Optische Darstellung

- MLQR-Layerberechnung;
- QR-Rastererzeugung;
- gleichmäßige Chunkverteilung;
- Rendern kompletter Packetgruppen;
- Rückgabe der fertigen Raster in einem Batch.

### 5.3 Was Go nicht tun soll

- keine Datenbank öffnen;
- keine SQLCipher-Schlüssel kennen;
- keine Kamera oder Berechtigung steuern;
- keine Material-3-UI rendern;
- keinen Flutter-Navigationszustand verwalten;
- keine dauerhaften Schlüssel speichern;
- keine Netzwerkverbindungen öffnen;
- keine Gesundheitsdaten in Logs ausgeben.

## 6. FFI-Design für Performance

### 6.1 Batch statt Einzelaufrufe

Die FFI-Grenze ist relativ teuer, weil Daten zwischen Dart- und Go-Speicher
kopiert werden. Deshalb gelten folgende Regeln:

- ein kompletter Payload-Encode pro Transfer;
- eine komplette Chunkgruppe pro MLQR-Renderaufruf;
- ein kompletter Chunkbatch pro Decode-Aufruf;
- keine Übergabe einzelner Bytes;
- keine Übergabe einzelner QR-Module;
- feste Binärformate mit Längenfeldern;
- Vorallokation bei bekannten Größen;
- genau ein explizites Freigeben jedes Go-Ergebnisbuffers.

### 6.2 Speicher und Kopien

Die aktuelle C-Bridge nutzt `C.GoBytes` und `C.CBytes`. Das ist korrekt, aber
es entstehen Kopien. Der Benchmark muss deshalb die Kopierkosten getrennt von
der eigentlichen Kryptografie messen.

Wenn die Messung zeigt, dass die Kopien dominant werden, wird die Schnittstelle
nicht durch viele kleine Aufrufe erweitert. Stattdessen wird ein einzelner
Batch-Buffer mit klarer Ownership verwendet.

### 6.3 Parallelisierung

Die MLQR-Raster mehrerer unabhängiger Codes können gegebenenfalls parallel
berechnet werden. Die Reihenfolge der sichtbaren Frames muss danach stabil
bleiben.

GZIP und eine einzelne AES-GCM-Payload werden zunächst sequenziell verarbeitet,
weil zusätzliche Goroutines bei kleinen Datensätzen mehr Overhead als Nutzen
erzeugen können. Parallelisierung wird nur nach Benchmark eingeführt.

## 7. Flutter-Performance

- Kamera-Decoding läuft außerhalb des UI-Isolates.
- ViewModels veröffentlichen nur notwendige Zustandsänderungen.
- Das QR-Bild wird nur bei einem tatsächlich neuen Frame aktualisiert.
- Große Payloads werden nicht in jedem Widget-Build serialisiert.
- Repository- und Datenbankarbeit läuft asynchron.
- Listen werden unveränderlich weitergegeben, wenn kein Kopieren nötig ist.
- Die Material-3-UI verwendet Standardwidgets ohne zusätzliche Designsystem-
  Wrapper, sofern kein wiederverwendbares Verhalten vorliegt.
- Fortschritt und Status werden gezielt aktualisiert, nicht bei jedem
  Kameraframe an den gesamten Widgetbaum weitergereicht.

## 8. Benchmarkplan

### Go

```sh
cd native/transferengine
GOCACHE=/tmp/regelmaessig-go-cache go test ./... -bench=. -benchmem
GOCACHE=/tmp/regelmaessig-go-cache go test -race ./...
GOCACHE=/tmp/regelmaessig-go-cache go vet ./...
```

Zu messen sind:

- Kompression p50/p95;
- AES-GCM p50/p95;
- ECDH/HKDF p50/p95;
- Chunking;
- MLQR-Rendering;
- Peak-Speicher;
- vollständiger Encode-/Decode-Durchlauf.

### Flutter und reale Geräte

Zu messen sind:

- Snapshot-Vorbereitung;
- FFI-Laufzeit;
- Kamera-Dekodierung;
- erkannte Chunks pro Sekunde;
- Wiederholungen;
- sichtbare Frameanzahl;
- Import- und Commit-Zeit;
- Gesamtdauer;
- Go-Engine gegenüber Dart-Fallback.

Ein Zielwert wie „unter zwei Minuten“ darf erst als erreicht bezeichnet werden,
wenn er mit demselben definierten Jahresdatensatz, mindestens zehn
Wiederholungen und dokumentierten Geräten, Abständen und Lichtbedingungen
gemessen wurde.

## 9. Sicherheits- und Performance-Grenze

Performance darf keine Sicherheitsprüfung entfernen. Insbesondere dürfen
folgende Optimierungen nicht eingeführt werden:

- unverschlüsselte Fallback-Payloads im Release;
- Import vor vollständiger Authentizitätsprüfung;
- Weglassen des Sicherheitscodevergleichs;
- unbegrenzte Dekompression;
- globale Caches mit Gesundheitsdaten;
- Loggen von Passphrasen, Schlüsseln oder Snapshot-Inhalten;
- parallele Zustandsänderungen ohne kontrollierte Lebensdauer.

Die schnellste zulässige Implementierung ist daher eine Batch-Pipeline mit
wenigen FFI-Aufrufen, nicht eine verkürzte Sicherheitsprüfung.

## 10. Abnahmekriterien

- Go und Dart erzeugen für dieselben Testvektoren kompatible Chunks.
- Alle FFI-Buffer werden korrekt freigegeben.
- `go test`, `go test -race` und `go vet` laufen erfolgreich.
- Flutter-Analyse und relevante Flutter-Tests laufen erfolgreich.
- Der Releasepfad verwendet ausschließlich verschlüsselte Payloads.
- Der Flutter-Code bleibt für UI, Kamera, Biometrie und Speicher zuständig.
- Der Go-Code bleibt für Kompression, Kryptografie, Chunking und MLQR zuständig.
- Die Material-3-Komponenten erhöhen die Laufzeitabhängigkeiten nicht.
- Der gesamte Transfer funktioniert im Flugmodus.
