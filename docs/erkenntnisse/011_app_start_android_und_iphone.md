# Warum startet die App auf einem Gerät und auf dem anderen nicht?

## Datum

02-01-2027

## Beobachtung

Beim Testen hörte sich vieles gleich an: «Die App startet nicht.» Auf dem Android-Emulator brach ein Befehl im Terminal ab. Bei einem anderen Versuch öffnete sich die App und meldete einen Ladefehler. Auf dem iPhone blieben wir nach dem Antippen des Symbols auf dem Home-Bildschirm. Uns half die Frage: **Welchen Schritt hat die App nachweislich erreicht?**

## Wie wir zur Lösung kamen

1. **Android konnte den Release-Build nicht fertigstellen.** Bei `flutter run --release` stand unter «What went wrong» die Meldung `Release signing requires CM_KEYSTORE_PATH`. Gradle, das Android-Bauwerkzeug, erwartete den Schlüssel für den Play-Upload bereits beim Bauen der lokalen Installationsdatei (APK). Der Emulator hatte also noch keine neue App bekommen. Wir änderten die Konfiguration so, dass Gradle eine lokale Release-APK mit dem Entwicklerschlüssel signieren kann. Der Flutter-Code läuft dabei weiterhin im Release-Modus. Das App-Bundle für Google Play verlangt weiterhin den Upload-Schlüssel. Wir prüften beides: Die lokale APK startete, und der Bundle-Build brach ohne Upload-Schlüssel wie vorgesehen ab.

2. **Android zeigte bei der ersten Nutzung einen Ladefehler.** «Deine Einträge konnten nicht geladen werden» kam aus der bereits laufenden App. Auch bei null Einträgen muss sie die Datenbank öffnen, bevor sie weiss, dass diese leer ist. Im Geräteprotokoll sahen wir, dass Android die Anweisung `PRAGMA secure_delete = ON` ablehnte. Diese Einstellung liefert einen Wert zurück. Wir wechselten deshalb von `execute` zu `rawQuery`, der Methode für Anweisungen mit Rückgabe. Beim nächsten Start zeigte die Übersicht «Noch keine Zyklusdaten».

3. **Das iPhone blieb beim Öffnen auf dem Home-Bildschirm.** Laut Geräteprotokoll wartete iOS 20 Sekunden auf den Start und beendete den Versuch mit dem Code `0x8BADF00D`. Weitere Versuche verwiesen noch auf dieselbe Prozess-ID, obwohl iOS den Prozess bereits als beendet gemeldet hatte. Nach einem Neustart des iPhones öffnete sich die App. Welcher Aufruf den ursprünglichen Start blockiert hatte, blieb offen.

4. **Die Dev-Version war sichtbar, während Flutter weiter wartete.** Auf dem iPhone sahen wir nach dem Start über Xcode die Übersicht mit dem roten «Dev»-Banner. Flutter suchte auf dem Mac noch nach dem Dart-Debugdienst. Über diesen Dienst schickt Flutter beim Entwickeln Codeänderungen an die laufende App. Wir verbanden ein zweites Terminal per USB mit `flutter attach` und lösten mit `r` einen Hot Reload aus. Erst die Bestätigung im Terminal zeigte uns, dass auch die Verbindung für Codeänderungen funktionierte.

## Erkenntnis

Bei der nächsten Fehlersuche halten wir zuerst fest, was auf dem Gerät sichtbar ist und was im Terminal steht. Scheitert der Build, lesen wir die erste konkrete Fehlermeldung des Bauwerkzeugs. Bleibt das Gerät nach dem Antippen auf dem Home-Bildschirm, prüfen wir das Startprotokoll des Betriebssystems. Zeigt die App schon eine Meldung, untersuchen wir den Vorgang, der diese Meldung auslöst. So kamen wir beim leeren Kalender bis zur fehlerhaften Datenbankanweisung.

## Auswirkung auf das Projekt

Mit `flutter run` starten wir den Debug-Build mit Dev-Banner. Mit `flutter run --release` testen wir den Release-Build. Sind mehrere Geräte verbunden, wählen wir das Ziel mit `-d` und der Geräte-ID aus `flutter devices`. Die Befehle für den Start und für die Verbindung per USB stehen in der [Projekt-README](../../README.md#lokal-starten-und-prüfen).

Auf dem Android-Emulator erreichten beide Builds die Übersicht. Auf dem iPhone 13 Pro Max bestätigten wir den Debug-Start samt Hot Reload über USB. Beim Release-Build beendeten wir den App-Prozess vor jedem Versuch vollständig. Bei fünf von fünf solchen Kaltstarts war anschliessend App-Inhalt sichtbar.

Für die Store-Freigabe steht noch ein eigener Test aus: Wir installieren das über Google Play Internal Testing verteilte Bundle auf einem physischen Android-Gerät und den über TestFlight verteilten Build auf dem iPhone. Damit prüfen wir auch den Weg vom Store bis zum ersten sichtbaren Bildschirm.
