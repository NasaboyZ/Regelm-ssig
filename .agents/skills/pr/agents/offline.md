# Offline- und Air-Gap-Richtlinie

## Geltungsbereich

Diese Richtlinie gilt für jede Änderung an der Regelmässig-App, ihren Flutter-
Plugins, nativen Plattformkonfigurationen, dem Go-Transferengine, Tests und
Build-Artefakten. Die App ist ein vollständig lokales System für reproduktive
Gesundheitsdaten.

## Verbindliche Systeminvariante

Der Produktablauf MUSS ohne Server, Cloud, Benutzerkonto, Internet, WLAN,
Bluetooth oder Netzwerk-Sockets funktionieren. Der Gerätewechsel erfolgt
ausschließlich über den optischen Kanal:

```text
Gerät A: Display → Multi-Layer-QR-Sequenz → Kamera: Gerät B
```

Gesundheitsdaten DÜRFEN die Geräte nur verschlüsselt und über diesen optischen
Kanal verlassen. Die App DARF keine Netzwerkverbindung aufbauen.

## Erlaubte Berechtigungen

- **Kamera:** erlaubt, weil sie für das Scannen des optischen Transfers benötigt
  wird.
- **Lokale Mitteilungen:** erlaubt, wenn Termin-Erinnerungen aktiviert sind.
- **Lokaler verschlüsselter Speicher:** erforderlich für die Kernfunktion.

WLAN-, Internet-, Bluetooth-, lokale Netzwerk- oder Netzwerkserver-Berechtigungen
sind im Release-Produktbuild nicht zulässig. Jede Ausnahme braucht eine
begründete Architekturentscheidung und eine ausdrückliche Freigabe.

## Debug, Profile und Release trennen

Flutter-Debugging und Hot Reload können technische Netzwerkberechtigungen für
den Flutter-VM-Service benötigen. Das ist eine Entwicklungsfunktion und kein
Produktverhalten.

- Debug/Profile: technische Entwicklungsberechtigungen dürfen vorhanden sein;
  nur synthetische Testdaten verwenden und die Einschränkung dokumentieren.
- Release: keine unnötigen Netzwerkberechtigungen oder Netzwerk-Entitlements.
- Aussagen zur vollständigen Offline-Fähigkeit gelten ausschließlich für den
  geprüften Release-Build.

## Prüfregeln für Änderungen

Der Agent MUSS bei jeder relevanten Änderung prüfen:

- keine HTTP-, HTTPS-, Socket-, WLAN-, Bluetooth- oder Cloud-Aufrufe
- keine neue Abhängigkeit mit verstecktem Netzwerkverhalten ohne Begründung
- keine Datenübertragung über Plattformkanäle außerhalb des QR-Transfers
- keine Netzwerkberechtigung im finalen Release-Manifest
- keine produktiven Netzwerk-Entitlements auf Apple-Plattformen
- keine Gesundheitsdaten in Debug-Logs oder Entwicklungsdiensten
- Kamera-Lifecycle und lokale Speicherung funktionieren im Flugmodus
- Flutter bleibt Besitzer von UI, Tracking-Domain und lokalem Speicher
- Go bleibt auf lokale Kompression, Verschlüsselung, Chunking und MLQR begrenzt

## WLAN- oder Netzwerkabfrage diagnostizieren

Wenn ein Gerät nach WLAN oder lokalem Netzwerk fragt, darf der Agent die Ursache
nicht vermuten. Er MUSS sie reproduzieren und klassifizieren:

1. exakten Wortlaut und Plattform dokumentieren;
2. Debug-, Profile- und Release-Build getrennt ausführen;
3. effektive Berechtigungen des installierten Bundles prüfen;
4. Plugins, Plattformkanäle und native Konfigurationen auf Netzwerkzugriffe prüfen;
5. Start, lokale Erfassung, Speicherung, QR-Erzeugung, Kamera-Scan und Transfer
   im Flugmodus testen;
6. Laufzeitverkehr während dieser Abläufe mitschneiden;
7. Betriebssystemverkehr klar von App-verursachtem Verkehr unterscheiden;
8. die Ursache und die Korrektur als reproduzierbare Evidenz dokumentieren.

Eine Kamera- oder Mitteilungsabfrage ist keine WLAN-Abfrage und muss getrennt
begründet und getestet werden.

## Offline-Abnahmematrix

Ein Release-Build erfüllt die Offline-Anforderung erst, wenn alle folgenden
Szenarien erfolgreich sind:

- App-Start im Flugmodus
- lokale Erfassung im Flugmodus
- lokales Speichern und Laden im Flugmodus
- Erzeugung von Multi-Layer-QR-Codes im Flugmodus
- Kamera-Scan im Flugmodus
- vollständiger Transfer zwischen zwei Geräten ohne WLAN und Internet
- Entschlüsselung und Integritätsprüfung auf dem Zielgerät
- keine ausgehenden App-Netzwerkverbindungen während des Produktablaufs
- keine unnötige Netzwerkberechtigung im Release-Bundle

Das primäre Messkriterium lautet:

```text
Ausgehende Netzwerkverbindungen der App während des Produktablaufs: 0
```

## Dokumentation und wissenschaftliche Evidenz

Architekturdiagramme, README, Sicherheitskonzept, Testberichte und die
Bachelorarbeits-Evidenz MÜSSEN denselben Offline-Datenfluss beschreiben. Jede
Messung muss Build-Typ, Plattform, Version, Testablauf und Ergebnis nennen.

Der Agent MUSS veraltete Aussagen markieren, insbesondere wenn Dokumentation
den QR-Transfer als geplant beschreibt, obwohl er bereits implementiert ist.

## Abschlusskriterien

Eine Änderung ist offline-konform, wenn:

- keine neue Netzwerkabhängigkeit eingeführt wurde;
- die Release-Berechtigungen geprüft wurden;
- relevante Tests im Flugmodus erfolgreich waren;
- bei Transferänderungen ein Ende-zu-Ende-Test ohne WLAN durchgeführt wurde;
- die Anzahl ausgehender App-Verbindungen mit `0` belegt ist;
- Ausnahmen und Restrisiken dokumentiert sind.
