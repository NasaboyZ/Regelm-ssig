# Die App startet auf dem iPhone, aber die Einträge fehlen

## Datum

25-12-2026

## Beobachtung

Nach einer Änderung am Kamera-Autofokus sahen wir auf dem iPhone 13 Pro Max beim Öffnen der App nur eine weisse Fläche. Auch ein Neustart des iPhones half nicht. Weil das Problem nach der Kameraänderung aufgetreten war, hatten wir zuerst den Autofokus im Verdacht. Gleichzeitig zeigte Xcode viele Warnungen von SQLCipher, der Bibliothek für unsere verschlüsselte Datenbank. Wir wussten zu diesem Zeitpunkt noch nicht, wo der Start hängen blieb.

## Wie wir zur Lösung kamen

1. **Wir schauten auf das Gerät und auf die letzte Meldung.** Beim iPhone-17-Simulator brach Xcode schon beim Prüfen des Datenbank-Plugins ab. Eine auf dieses Plugin begrenzte Anpassung der Modulprüfung für Simulatoren behob den Buildfehler. Auf dem echten iPhone war der Build dagegen bereits fertig. Dort meldete Flutter, dass die Verbindung zum Debugger länger dauerte. Der Debugger ist das Werkzeug, mit dem wir eine laufende App beim Entwickeln beobachten können.
2. **Wir starteten dieselbe App auf dem iPhone ohne Debugger.** Dafür installierten wir einen Release-Build, also die Version, die eigenständig auf dem Gerät laufen kann. Jetzt war die Oberfläche sichtbar. Damit hatten wir einen Weg gefunden, die App zu öffnen. Warum der frühere Debug-Start hängen blieb, blieb offen.
3. **Erst beim Benutzen fiel der zweite Fehler auf.** In der Erfassung stand «Deine Einträge konnten nicht geladen werden». Auch «Erneut versuchen» half nicht. Beim Übertragen vom Simulator auf das iPhone schienen gescannte Daten zu verschwinden. Wir verfolgten im Code, was nach dem Scan passiert. Vor dem Speichern lädt die App die vorhandenen Einträge, damit sie die empfangenen Daten mit ihnen zusammenführen kann. Genau diesen Lesezugriff braucht auch die manuelle Erfassung.
4. **Wir prüften, wie die Datenbank geöffnet wird.** Die App verlangte dafür in jedem Build dieselben Testschlüssel. Der Code gab sie aber nur im Debug-Modus frei. Im Release-Modus brach deshalb jeder Versuch ab, noch bevor die App die Datenbank öffnen konnte. Das erklärte auch, warum ein erneuter Versuch zum selben Ergebnis führte. Bei diesem Abbruch wurde kein Eintrag gelöscht.

## Erkenntnis

«Build erfolgreich» sagte uns, dass Xcode die App bauen konnte. Ob ein Eintrag den nächsten Start überlebt, konnten wir erst prüfen, indem wir ihn speicherten, die App vollständig beendeten und ihn wieder öffneten. Dass Erfassung und QR-Import gleichzeitig ausfielen, war der entscheidende Hinweis auf die gemeinsam verwendete Datenbank.

## Auswirkung auf das Projekt

Die App erzeugt jetzt eigene Schlüssel und legt sie auf dem iPhone im Schlüsselbund ab. Das ist der geschützte Speicher von iOS. Die Schlüssel stehen damit auch beim normalen Start zur Verfügung, ohne dass jemand eine Passphrase eingeben muss. Beim ersten Anlegen der neuen Datenbank übernimmt die App vorhandene Einträge aus der früheren SQLCipher-Testdatenbank. Die alte Datei bleibt erhalten. [Schlüsselverwaltung](../../lib/services/device_tracking_keys.dart) · [Datenbank und Übernahme](../../lib/services/sqlcipher_tracking_storage.dart)

Auf dem iPhone 13 Pro Max speicherten wir in einer separaten Testdatenbank einen Eintrag über die Erfassung und einen zweiten über den QR-Import. Nach einem vollständigen Neustart waren beide wieder lesbar. Für diesen automatisierten Test verwendeten wir ein erzeugtes Multi-Layer-QR-Bild als Eingabe für den Bilddecoder. Anschliessend bestätigte der Nutzer, dass die korrigierte App auf seinem iPhone funktioniert. [Integrationstests zur Speicherung und zum Import](../../integration_test/sqlcipher_tracking_storage_test.dart)
