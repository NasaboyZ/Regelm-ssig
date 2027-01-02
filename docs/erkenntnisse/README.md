# Erkenntnisse

In diesem Ordner halten wir Erkenntnisse fest, die während der Entwicklung,
bei Tests oder bei der Auswertung entstehen. Ein Eintrag beschreibt eine
tatsächliche Beobachtung und welche Schlussfolgerung wir daraus für das
Projekt ziehen. Vermutungen und offene Fragen werden ausdrücklich als solche
gekennzeichnet.

Begründungen für gewählte Lösungen und Architekturentscheidungen stehen im
Ordner [begruendungen](../begruendungen/). Wenn eine Erkenntnis zu einer
Entscheidung führt, werden die beiden Dokumente miteinander verlinkt.

Pro Erkenntnis wird eine Markdown-Datei mit einem aussagekräftigen Namen
angelegt, beispielsweise `001_kurzer_titel.md`. Die folgende Vorlage wird
kopiert und anhand der tatsächlichen Beobachtung ausgefüllt.

## Dokumentierte Erkenntnisse

- [001: iOS Deployment Target und Simulator-Build](001_ios_deployment_target.md)
- [002: Device Hub ersetzt die Simulator-App in Xcode 27](002_xcode_27_device_hub.md)
- [003: SQLCipher-Speicherung und aktuelle Daten in TablePlus](003_sqlcipher_speicherung_und_tableplus.md)
- [004: Verschlüsselungsprüfung an echter Flutter-Datenbank und sqlmap-Labor](004_verschluesselungspruefung.md)
- [005: iPhone-Erkenntnisse zu Bedienbarkeit und Design](005_iphone_bedienbarkeit_und_design.md)
- [006: Aktueller Stand des MLQR-Transferproblems](006_transferproblem_aktueller_stand.md)
- [007: MLQR-Transfer-Durchbruch durch kompaktere Sequenz](007_mlqr_transfer_durchbruch.md)
- [010: Die App startet auf dem iPhone, aber die Einträge fehlen](010_iphone_start_und_speicherung.md)
- [011: Warum startet die App auf einem Gerät und auf dem anderen nicht?](011_app_start_android_und_iphone.md)

## Vorlage

```markdown
# Titel der Erkenntnis

## Datum

TT-MM-JJJJ

## Beobachtung

Was haben wir konkret beobachtet? In welchem Zusammenhang trat es auf?
Wenn vorhanden: Test, Messung oder andere Belege verlinken.

## Erkenntnis

Was lernen wir daraus? Welche Unsicherheiten oder offenen Fragen bleiben?

## Auswirkung auf das Projekt

Welche konkrete Anpassung oder weitere Untersuchung folgt daraus?
Falls keine Änderung nötig ist, dies kurz begründen.
Zugehörige Architekturentscheidungen bei Bedarf verlinken.
```
