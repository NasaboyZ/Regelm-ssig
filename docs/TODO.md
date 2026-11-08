# TODO – Regelmässig

Diese Liste beschreibt den Stand der offenen Arbeiten nach den Entwicklungsnotizen bis zum 8. November 2026. Sie trennt technische Umsetzung, empirische Messungen und Nachweise für die Bachelorarbeit. Ein Punkt darf erst als erledigt markiert werden, wenn die zugehörige Prüfung und der Beleg vorhanden sind.

## 1. Zuerst erledigen: reproduzierbare Beweissicherung

- [ ] Für jeden Testlauf automatisch einen eigenen Artefaktordner mit Zeitstempel anlegen.
- [ ] Im Artefaktordner mindestens speichern: verwendeter Befehl, Git-Commit, Gerät, Betriebssystem, App-Build, Log, Datenbank und vorhandene `-wal`-, `-shm`- oder `-journal`-Dateien.
- [ ] Testläufe so ausführen, dass die App beziehungsweise Datenbank nicht vor der Sicherung gelöscht wird (`--no-uninstall` oder gleichwertiger Ablauf).
- [ ] Nach jedem Lauf prüfen, ob die erwarteten Dateien tatsächlich vorhanden sind.
- [ ] Einen kurzen Bericht erzeugen: Testziel, Eingabe, Ergebnis, Belegpfad und Einschränkung der Aussage.
- [ ] Den früheren Lauf ohne gesichertes Artefakt als Fehlversuch dokumentiert lassen; nicht nachträglich als Beweis verwenden.

**Erledigt ist dieser Block, wenn:** ein neuer Test von einer anderen Person anhand des Befehls und des Artefaktordners nachvollzogen werden kann.

## 2. Verschlüsselung und Schlüsselverwaltung

- [ ] Entscheiden, wie der Datenbankschlüssel im Produktivpfad erzeugt und gespeichert wird.
- [ ] Öffentliche Debug-Schlüssel aus dem Produktivpfad entfernen oder eindeutig auf Testbuilds begrenzen.
- [ ] Einen vollständigen Passphrase-Fluss umsetzen: Eingabe, Schlüsselableitung, Öffnen der Datenbank, Fehlermeldung bei falscher Passphrase und Abbruch.
- [ ] Prüfen, ob und wie Biometrie verwendet werden soll. Falls sie nicht umgesetzt wird, dies ausdrücklich als offene Funktion dokumentieren.
- [ ] Das Verhalten bei vergessener Passphrase, verlorenem Gerät und Wiederherstellung festlegen.
- [ ] Die Schlüsselverwaltung auf mindestens einem echten iOS-Gerät prüfen.
- [ ] Falls Android Teil des Anspruchs bleibt: denselben Ablauf auf einem Android-Gerät prüfen.
- [ ] Die Dauer und den Ressourcenverbrauch der Schlüsselableitung auf echter Hardware messen, sobald der Passphrase-Fluss eingebaut ist.
- [ ] Backups und Wiederherstellung prüfen: Welche Dateien werden gesichert, und bleiben die Daten ohne Schlüssel unlesbar?

**Wichtig:** Die vorhandene Verschlüsselungsprüfung mit künstlichen Daten und öffentlichen Debug-Schlüsseln ist ein Entwicklungsnachweis. Sie ist kein Nachweis für produktiven Schutz echter Gesundheitsdaten.

## 3. Optischer Transfer: Messreihe statt Einzelbeobachtung

Der Transfer zwischen zwei physischen Geräten wurde bereits einmal erfolgreich beobachtet. Offen ist die systematische Messung der Robustheit.

- [ ] Einen festen Jahresdatensatz als Testeingabe einfrieren und seine Version beziehungsweise Prüfsumme notieren.
- [ ] Sender und Empfänger eindeutig festlegen und Modell, Betriebssystem, App-Build und Displayeinstellungen protokollieren.
- [ ] Einen festen Abstand beziehungsweise mehrere definierte Abstände festlegen, zum Beispiel 10, 20 und 30 cm.
- [ ] Mindestens drei Beleuchtungssituationen festlegen und möglichst messbar beschreiben: dunkel, normale Raumbeleuchtung und helles Umgebungslicht.
- [ ] Für jedes getestete Layerprofil die gleiche Messung durchführen: 3, 5, 7, 9 und – falls noch unterstützt – 15 Nutzdaten-Layer.
- [ ] Pro Kombination mindestens zehn Wiederholungen durchführen.
- [ ] Pro Lauf messen und speichern:
  - [ ] Vorbereitungszeit
  - [ ] Anzahl Chunks und Codes
  - [ ] erkannte Chunks
  - [ ] verworfene Frames oder Codes
  - [ ] Wiederholungen
  - [ ] Erkennungszeit pro Code
  - [ ] Zeit für Rekonstruktion und Speicherung
  - [ ] Gesamtdauer
  - [ ] erfolgreich oder abgebrochen
- [ ] Erfolgsquote berechnen.
- [ ] p95-Erkennungszeit berechnen.
- [ ] Prüfen, ob das Ziel von weniger als 120 Sekunden für den Jahresdatensatz erreicht wird.
- [ ] Prüfen, ob das vorläufige Ziel von höchstens fünf Sekunden pro Code erreicht wird.
- [ ] Die Ergebnisse für Dart-Fallback und geladenes Go-Artefakt getrennt auswerten.
- [ ] Nicht nur „hat funktioniert“ notieren, sondern auch die Bedingungen und die Anzahl der Versuche.

**Formeln für die Auswertung:**

```text
K = ceil(B / C)
N = ceil(K / L)
q = floor(K / N)
r = K mod N
```

Dabei ist `B` die Datenmenge nach Serialisierung, Kompression und Verschlüsselung, `C` die effektive Chunkkapazität, `L` die maximale Nutzdaten-Layerzahl, `K` die Chunkanzahl und `N` die Codeanzahl. `r` Codes erhalten `q + 1` Chunks, die übrigen Codes `q` Chunks.

```text
Gesamtdauer = Vorbereitungszeit
            + Erkennungszeit aller Codes
            + Zeit für Codewechsel
            + Zeit für Wiederholungen
            + Abschlusszeit
```

Die Formeln planen die Datenverteilung. Sie beweisen nicht, dass eine Kamera den Code zuverlässig erkennt.

## 4. Verschlüsselten Transfer vollständig machen

- [ ] Empfangsoberfläche um die Passphrase-Eingabe ergänzen.
- [ ] Verschlüsselte Chunks am Empfänger mit der eingegebenen Passphrase verarbeiten.
- [ ] Falsche Passphrase, beschädigte Chunks, fehlende Chunks und Abbruch verständlich anzeigen.
- [ ] Erst nach vollständiger Rekonstruktion, Integritätsprüfung und Speicherung Erfolg melden.
- [ ] Den vollständigen verschlüsselten Transfer zwischen zwei echten Geräten testen.
- [ ] Den Test mit demselben Artefaktprinzip wie die optische Messreihe dokumentieren.

## 5. Bedienbarkeit auf echter Hardware

- [ ] Testgerät, iOS-Version, App-Build und Schriftgrösse bei jedem Bedienungstest notieren.
- [ ] Kleine Schriften und Bedienflächen vergrössern beziehungsweise auf ausreichende Abstände prüfen.
- [ ] Geöffnete Kategorien übersichtlicher gruppieren.
- [ ] Notizfeld mit geöffneter Tastatur prüfen und das beobachtete Verschwinden des Textes reproduzieren oder als nicht reproduzierbar festhalten.
- [ ] Terminerfassung, Gewicht und Temperatur erneut prüfen.
- [ ] Rückmeldungen, Home-Screen und Zyklusverlauf auf Lesbarkeit und Erreichbarkeit prüfen.
- [ ] Testaufgaben für eine kleine Zielgruppenprüfung formulieren.
- [ ] Rückmeldungen, Änderungen und anschliessende Wiederholungsprüfung datiert dokumentieren.
- [ ] Einen Screencast von zwei bis drei Minuten mit dem tatsächlichen Entwicklungsstand aufnehmen.

## 6. Technische und fachliche Dokumentation aktualisieren

- [ ] Nach jeder Messreihe eine Erkenntnisdatei mit Datum, Testziel, Aufbau, Rohdaten, Ergebnis und Grenze der Aussage erstellen.
- [ ] In der Bachelorarbeit digitale Tests, Simulatorprüfungen und physische Geräteversuche getrennt beschreiben.
- [ ] Die einmalige erfolgreiche Geräteübertragung nicht als allgemeine Erfolgsquote formulieren.
- [ ] Die subjektive Angabe „fühlt sich etwa 30-mal schneller an“ nicht als Benchmark verwenden.
- [ ] Nach der Messreihe Kapitel 4, Kapitel 5 und die technische Dokumentation mit den tatsächlichen Zahlen aktualisieren.
- [ ] Nur Behauptungen übernehmen, für die ein Artefakt oder ein klar beschriebenes Beobachtungsprotokoll vorhanden ist.
- [ ] Offene Punkte nach der Umsetzung aus Kapitel 4/5 entfernen oder mit dem tatsächlichen Ergebnis ersetzen.
- [ ] Die widersprüchlichen alten Aussagen zum Stand des Hardwaretests in älteren Notizen als historische Stände kennzeichnen; die aktuelle Erkenntnisdatei muss den letzten Stand eindeutig nennen.

## 7. Empfohlene Reihenfolge

1. Artefaktsicherung automatisieren.
2. Festen Jahresdatensatz und Messprotokoll vorbereiten.
3. Eine Gerätekombination mit zehn Wiederholungen messen.
4. Ergebnisse inklusive Erfolgsquote, p95 und Gesamtdauer auswerten.
5. Passphrase-Fluss und verschlüsselten End-to-End-Transfer fertigstellen.
6. Bedienbarkeit auf echter Hardware erneut prüfen.
7. Bachelorarbeit und technische Dokumentation mit den tatsächlich erhobenen Ergebnissen aktualisieren.

## Bereits nachgewiesen

- [x] Lokale Datenhaltung mit SQLCipher und zusätzlicher Payloadverschlüsselung als Entwicklungsstand.
- [x] 36 von 36 dokumentierte digitale Transfer-Tests bestanden.
- [x] Ein Jahresdatensatz zwischen zwei physischen Geräten übertragen und wiederhergestellt.
- [x] Layerprofile und Berechnungsmodell für Chunk- und Codeverteilung dokumentiert.
- [x] Verkürzte Sendesequenz mit einem Recovery-Pass dokumentiert.

Diese Punkte bleiben trotzdem begrenzt: Sie ersetzen weder produktive Schlüsselverwaltung noch eine wiederholte physische Messreihe.
