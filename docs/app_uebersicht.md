# Regelmässig – High-Level-Übersicht

Diese Seite zeigt die App auf einer Ebene, die auch ohne Kenntnis des Quellcodes
verständlich ist. Sie beschreibt den normalen Produktfluss: Gesundheitsdaten
werden lokal erfasst, lokal verschlüsselt gespeichert und bei einem Gerätewechsel
direkt per Multi-Layer-QR-Code übertragen.

![High-Level-Übersicht von Regelmässig](app_highlevel.svg)

## Was die Nutzerinnen und Nutzer sehen

Die App hat vier zentrale Bereiche:

- **Startseite:** aktueller Zyklus, Zusammenfassung und nächste relevante Tage
- **Zyklusverlauf:** Kalender und historische Einträge
- **Erfassung:** Tagesdaten, Symptome, Notizen, Blutung, Verhütung und weitere Kategorien
- **Transfer:** Daten sicher von einem Gerät auf ein anderes übertragen

## Was im Hintergrund passiert

Alle Gesundheitsdaten bleiben auf dem Gerät. Die Anwendung verwendet ein lokales
Repository und eine verschlüsselte SQLCipher-Datenbank. Die einzelnen Dateninhalte
werden zusätzlich verschlüsselt. Für den Transfer werden die Daten in Pakete und
Chunks aufgeteilt, als farbige Multi-Layer-QR-Codes dargestellt und vom anderen
Gerät über die Kamera wieder zusammengesetzt.

Es gibt in diesem Datenfluss **keinen Server, keine Cloud und kein Benutzerkonto**.

## Beispielbilder der Oberfläche

| Startseite | Tageserfassung | Zyklusverlauf |
|---|---|---|
| ![Startseite](../assets/screens/homescreen.png) | ![Tageserfassung](../assets/screens/erfassebscreeb.png) | ![Zyklusverlauf](../assets/screens/ZyklusverlaufScreen.png) |

| Transfer | Erfolgreicher Transfer |
|---|---|
| ![Transfer](../assets/screens/Sicherer%20Transfer%20zwischen%20Ger%C3%A4ten.png) | ![Transfer erfolgreich](../assets/screens/Daten%C3%BCbertragung%20erfolgreich%20abgeschlossen.png) |

## Vertiefungen

- [Technische MVVM-Architektur](entwicklung/architektur.adoc)
- [Transferarchitektur Flutter und Go](entwicklung/transfer_architektur_flutter_go.md)
- [Speicherablauf und Verschlüsselung](entwicklung/speicherablauf.adoc)
