# Sicherheitskonzept für den Offline-Transfer

**Projekt:** Regelmässig  
**Dokumenttyp:** Sicherheitsbegründung für die Bachelorarbeit  
**Stand:** 22. November 2026  
**Geltungsbereich:** Optischer Transfer von Gesundheitsdaten zwischen zwei Geräten

## 1. Zweck und Ausgangslage

Ich entwickle Regelmässig als vollständig lokale Offline-Anwendung. Die
Gesundheitsdaten sollen ohne Konto, Cloud, WLAN, Bluetooth oder Server von
einem alten Telefon auf ein neues Telefon übertragen werden. Der technische
Kanal ist der Bildschirm des sendenden Telefons und die Kamera des
empfangenden Telefons.

Bei der Analyse des bisherigen Transferpfads habe ich jedoch eine zentrale
Sicherheitslücke festgestellt: Ein beliebiges Telefon mit derselben App kann
die angezeigten QR-Codes scannen. Wenn die Payload unverschlüsselt ist, kann
dieses Telefon die Daten lesen, obwohl es nicht das neue Telefon der betroffenen
Person ist.

Der aktuelle Code enthält zwar bereits einen verschlüsselten Codec mit
AES-GCM, der produktive UI-Pfad verwendet jedoch noch eine explizite
Entwicklungsfunktion für unverschlüsselte Payloads. Gleichzeitig lehnt das
Empfangs-ViewModel verschlüsselte Chunks derzeit ab, weil der neue
Pairing-/Schlüsselfluss noch nicht integriert ist. Dieser Zustand darf nicht
als Release-Sicherheitsniveau bezeichnet werden.

## 2. Bedrohungsmodell

Ich gehe von folgenden Angreifern aus:

1. Eine dritte Person befindet sich in der Nähe und filmt oder fotografiert
   die QR-Sequenz.
2. Eine dritte Person besitzt ein Telefon mit derselben App und versucht,
   die Sequenz ohne Zustimmung zu scannen.
3. Eine dritte Person versucht, die QR-Daten während des Transfers zu
   verändern oder einen alten Transfer erneut einzuspielen.
4. Eine dritte Person versucht, sich zwischen die beiden Geräte zu stellen
   und eigene öffentliche Schlüssel einzuschleusen.

Ich nehme nicht an, dass ein kompromittiertes oder rootiertes Betriebssystem
vollständig durch die App geschützt werden kann. Wenn ein Gerät selbst unter
der Kontrolle eines Angreifers steht oder die Benutzerin beziehungsweise der
Benutzer absichtlich einen falschen Sicherheitscode bestätigt, kann die App
diese Entscheidung nicht technisch rückgängig machen.

## 3. OWASP A04:2025 – Cryptographic Failures

Referenz: [OWASP A04:2025 – Cryptographic Failures](https://top10.owasp.org/2025/A04_2025-Cryptographic_Failures/)

### 3.1 Was bei A04 geschützt werden muss

A04 beschreibt Fehler bei fehlender, schwacher oder falsch eingesetzter
Kryptografie. Für meine App sind besonders diese Punkte relevant:

- Gesundheitsdaten dürfen nicht als Klartext über einen beobachtbaren Kanal
  übertragen werden.
- Schlüssel müssen mit kryptografisch sicherer Zufallsquelle erzeugt werden.
- Passwörter dürfen nicht direkt als Verschlüsselungsschlüssel verwendet
  werden.
- Verschlüsselung muss authentifiziert sein, damit Manipulationen erkannt
  werden.
- Nonces dürfen bei demselben Schlüssel nicht wiederverwendet werden.
- Ein Schlüsselaustausch ohne Identitätsbestätigung ist kein vollständiger
  Schutz gegen Man-in-the-Middle-Angriffe.
- Entwicklungs- und Downgradepfade dürfen die Verschlüsselung nicht umgehen.

### 3.2 Konkretes Risiko im bisherigen Transfer

Der bisherige Entwicklungsfluss ruft sinngemäss
`encodeUnencryptedSnapshotForDevelopment` auf. Der resultierende Chunk hat
`encrypted = false`; die komprimierte Payload kann daher von jeder App gelesen
werden, die den QR-Code dekodiert.

Die vorhandene AES-GCM-Funktion schützt zwar einen anderen Codecpfad, aber eine
vorhandene sichere Funktion reicht nicht aus, wenn der Benutzerfluss weiterhin
eine unverschlüsselte Alternative anbietet. Das wäre ein kryptografischer
Bypass und ein unsicherer Fallback.

### 3.3 Meine Gegenmaßnahmen

Ich führe eine kurzlebige Sitzung mit diesen Bestandteilen ein:

1. Das empfangende Telefon erzeugt eine zufällige Transfer-ID, eine Challenge
   und einen ephemeren X25519-Schlüssel.
2. Das sendende Telefon erzeugt nach dem Scannen ebenfalls einen ephemeren
   X25519-Schlüssel.
3. Beide Geräte berechnen ein gemeinsames Geheimnis mit X25519.
4. HKDF-SHA-256 leitet daraus einen Sitzungsschlüssel ab.
5. Die komprimierte Payload wird mit AES-256-GCM verschlüsselt und
   authentifiziert.
6. Protokollversion, Transfer-ID, Challenge und beide öffentlichen Schlüssel
   werden als Kontext in die Schlüsselableitung beziehungsweise als AAD
   eingebunden.
7. Die Sitzung läuft nach kurzer Zeit ab und darf nur einmal verwendet werden.

Ich verwende keine Biometrie als gemeinsamen Schlüssel zwischen zwei Geräten.
Biometrie ist an das jeweilige Betriebssystem gebunden. Sie dient nur dazu,
auf jedem Gerät die lokale Freigabe eines sensiblen Vorgangs zu bestätigen.

### 3.4 Begründung in Ich-Form

> Ich verschlüssele die Gesundheitsdaten nicht nur im lokalen Speicher, sondern
> auch während des optischen Transfers. Ich behandle den Bildschirm-zu-
> Kamera-Kanal als öffentlich beobachtbar. Dadurch darf die Sicherheit nicht
> davon abhängen, dass niemand den QR-Code sieht. Ein Dritter kann den Code
> beobachten, erhält aber ohne den ausgehandelten Sitzungsschlüssel keinen
> lesbaren Inhalt.

## 4. OWASP A06:2025 – Insecure Design

Referenz: [OWASP A06:2025 – Insecure Design](https://top10.owasp.org/2025/A06_2025-Insecure_Design/)

### 4.1 Die fehlerhafte Designannahme

Das ursprüngliche Design setzt implizit voraus:

> Wenn ich den QR-Code auf meinem alten Telefon zeige, wird ihn nur mein neues
> Telefon scannen.

Diese Annahme ist nicht belastbar. Eine Kollegin oder ein Kollege kann die
gleiche App installieren und die Sequenz ebenfalls scannen. Der optische Kanal
liefert keine automatische Geräteidentität.

### 4.2 Sicheres Design

Der Transfer wird deshalb in zwei Phasen geteilt:

```text
Pairing-Phase:
  Empfänger-QR → Sender-QR → Sicherheitscode → Bestätigung auf beiden Geräten

Daten-Phase:
  Verschlüsselte MLQR-Sequenz → vollständige Prüfung → atomarer Import
```

Beide Geräte müssen an derselben Sitzung teilnehmen. Ein Gerät, das nur die
Daten-QRs beobachtet, besitzt nicht den Sitzungsschlüssel.

### 4.3 Schutz gegen Man-in-the-Middle

Ein ECDH-Schlüsselaustausch allein beweist noch nicht, mit welchem Gerät man
verbunden ist. Deshalb berechnen beide Geräte einen kurzen
Sicherheitscode aus dem vollständigen Handshake-Transcript. Der Code wird auf
beiden Bildschirmen angezeigt und von den Personen verglichen.

Wenn die Codes nicht übereinstimmen, wird die Sitzung abgebrochen. Die App
importiert in diesem Fall keine Daten.

### 4.4 Begründung in Ich-Form

> Ich verlasse mich nicht mehr auf die Annahme, dass nur mein neues Telefon den
> QR-Code sehen kann. Ich entwerfe den Transfer so, dass der optische Kanal
> öffentlich sein darf. Die eigentliche Vertrauensentscheidung wird durch den
> Zwei-Wege-Handshake, den sichtbaren Sicherheitscode und die ausdrückliche
> Bestätigung auf beiden Geräten getroffen.

## 5. OWASP A07:2025 – Authentication Failures

Referenz: [OWASP A07:2025 – Authentication Failures](https://top10.owasp.org/2025/A07_2025-Authentication_Failures/)

### 5.1 Warum eine identische App keine Authentisierung ist

Das bloße Vorhandensein der App sagt nichts darüber aus, ob das Gerät der
beabsichtigten Person gehört. Die App kann anhand des Package-Namens oder des
QR-Formats nicht erkennen, ob ein Telefon das neue persönliche Telefon oder
das Telefon einer anderen Person ist.

Die Authentisierung muss deshalb aus zwei Ebenen bestehen:

- lokale Benutzerfreigabe auf jedem Telefon;
- Bestätigung der gemeinsamen Transfersitzung zwischen den Telefonen.

### 5.2 Lokale Freigabe

Vor dem Export fragt das alte Telefon die lokale Authentisierung ab. Vor dem
endgültigen Import fragt auch das neue Telefon die lokale Authentisierung ab.
Verwendet werden die Plattformmechanismen für Biometrie und der vom
Betriebssystem geschützte Gerätecode als Fallback.

Ich verwende keine eigene App-PIN, weil diese zusätzliche Recovery-, Brute-
Force- und Sperrlogik benötigen würde. Es gibt auch keinen Button, mit dem
die sensible Freigabe einfach übersprungen werden kann.

### 5.3 Begründung in Ich-Form

> Ich verwende Biometrie nicht als übertragbares Geheimnis. Das wäre technisch
> falsch, weil biometrische Merkmale nicht zwischen den Geräten geteilt werden.
> Ich verwende Biometrie als lokale Step-up-Authentisierung: Die Person muss
> auf dem alten Telefon den Export und auf dem neuen Telefon den Import bewusst
> freigeben. Für die Geräteverbindung nutze ich einen separaten kryptografischen
> Sitzungsschlüssel.

## 6. OWASP A08:2025 – Software or Data Integrity Failures

Referenz: [OWASP A08:2025 – Software or Data Integrity Failures](https://top10.owasp.org/2025/A08_2025-Software_or_Data_Integrity_Failures/)

### 6.1 Integritätsanforderungen

Ein erfolgreicher Scan darf nicht automatisch einen Import auslösen. Der
Empfänger muss folgende Eigenschaften prüfen:

- identische Transfer-ID;
- identische Protokollversion;
- gültige Chunk-Anzahl;
- gültige Chunk-Indizes;
- keine widersprüchlichen Duplikate;
- vollständige Chunk-Menge;
- gültige Authentisierung der AES-GCM-Payload;
- gültige Dekompression;
- gültiges `TrackingSnapshot`-Modell;
- gültige Perioden und Datenstrukturen;
- atomarer Repository-Commit.

### 6.2 Replay-Schutz

Eine alte, gültig signierte Payload darf nicht als neuer Transfer akzeptiert
werden. Deshalb enthält jede Sitzung eine neue zufällige Transfer-ID und eine
Challenge. Die Empfängerseite verwirft abgelaufene oder bereits abgeschlossene
Sitzungen und leert die temporären Chunks nach Erfolg, Abbruch und Timeout.

### 6.3 Begründung in Ich-Form

> Ich schütze nicht nur die Vertraulichkeit der Daten, sondern auch ihre
> Integrität. Ein Transfer gilt erst als erfolgreich, wenn alle Chunks
> vollständig vorhanden, authentifiziert, dekomprimiert und als gültiger
> Snapshot geprüft sind. Ein beschädigter, unvollständiger oder alter Transfer
> darf niemals einen teilweise gültigen Datenbestand erzeugen.

## 7. Abgrenzung zur OWASP MASVS

Für die mobile Anwendung verwende ich zusätzlich den [OWASP MASVS](https://mas.owasp.org/MASVS/)
und den zugehörigen [MASTG](https://mas.owasp.org/MASTG/). Besonders relevant sind:

- MASVS-STORAGE für verschlüsselte lokale Speicherung und Schlüsselablage;
- MASVS-CRYPTO für sichere Algorithmen, Nonces, KDF und Schlüsselverwaltung;
- MASVS-AUTH für lokale Authentisierung und sensible Aktionen;
- MASVS-PLATFORM für Screenshots, Clipboard, Logs und Plattformkanäle;
- MASVS-CODE für sichere Fehlerbehandlung und Dependency-Prüfung;
- MASVS-PRIVACY für Datenminimierung und transparente Benutzerfreigaben.

Die OWASP Top 10 ist primär ein allgemeines Awareness-Dokument. Für die
mobile Verifikation der App behandle ich deshalb MASVS/MASTG als die
direktere technische Referenz.

## 8. Abnahmekriterien

Der sichere Transfer ist erst fertig, wenn:

- im Release keine unverschlüsselte Payload erzeugt wird;
- der Empfänger unverschlüsselte Payloads ablehnt;
- der Zwei-Wege-Handshake funktioniert;
- beide Geräte denselben Sicherheitscode anzeigen;
- eine Codeabweichung den Transfer beendet;
- Biometrie oder OS-Gerätecode vor Export und Import greift;
- Replay, Timeout und manipulierte Chunks abgelehnt werden;
- kein Snapshot vor vollständiger Prüfung gespeichert wird;
- keine Gesundheitsdaten geloggt werden;
- der gesamte Ablauf im Flugmodus funktioniert;
- während des Produktablaufs null Netzwerkverbindungen entstehen.
