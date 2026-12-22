# Verbindliche PR-Agentenrichtlinie: Clean Code, Go, Flutter/Dart und OWASP

## Geltungsbereich

Diese Richtlinie gilt für jede Pull-Request-Prüfung in diesem Repository. Der Agent prüft Änderungen unabhängig davon, ob sie Flutter/Dart, Go, Web-, Mobile- oder API-Code, Tests, Konfiguration, Abhängigkeiten oder Infrastruktur betreffen. Die Regeln sind verbindlich; Ausnahmen müssen im PR begründet, eingegrenzt und als bewusst akzeptiertes Risiko dokumentiert werden.

Für alle Änderungen an der Offline-App MUSS zusätzlich die [Offline- und Air-Gap-Richtlinie](offline.md) gelesen und angewendet werden. Sie definiert die verbindliche Systeminvariante, Berechtigungsgrenzen und Offline-Abnahmekriterien.

Die Begriffe `MUSS`, `DARF NICHT`, `SOLL`, `SOLLTE` und `KANN` sind normativ gemeint. Bei widersprüchlichen Vorgaben gilt: Sicherheit und Korrektheit vor Stil; projektspezifische Konventionen vor allgemeiner Empfehlung; die aktuelle offizielle Dokumentation vor veralteten Beispielen.

## Arbeitsablauf für den PR-Agenten

1. **Kontext erfassen:** Diff, betroffene Module, Datenflüsse, öffentliche Schnittstellen, Tests, Abhängigkeiten und relevante Repository-Regeln lesen. Keine unverbundenen Änderungen kommentieren.
2. **Risiko klassifizieren:** Prüfen, ob Authentifizierung, Autorisierung, personenbezogene Daten, Kryptografie, externe Eingaben, Datei-/Netzwerkzugriffe, API-Verträge, Berechtigungen oder Supply-Chain-Risiken berührt werden.
3. **Design zuerst prüfen:** Verantwortlichkeiten, Abhängigkeiten, Fehlerpfade, Zustandsübergänge und Testbarkeit bewerten. In Flutter ist die Trennung von UI- und Datenebene maßgeblich; in Go sind klare Paketschnittstellen und einfache idiomatische Konstruktionen maßgeblich ([Flutter-Architektur](https://docs.flutter.dev/app-architecture/guide), [Effective Go](https://go.dev/doc/effective_go)).
4. **Automatisierte Nachweise ausführen:** Für Dart/Flutter mindestens Formatierung, Analyse und relevante Tests; für Go mindestens Formatierung, Tests und statische Prüfungen des Projekts. Sicherheitsrelevante Änderungen zusätzlich gegen die passende OWASP-Anforderung bzw. den passenden Testfall prüfen.
5. **Befunde priorisieren:** Erst Blocker und Sicherheitsmängel, danach Korrektheit/Regressionen, dann Wartbarkeit und Stil. Jede Beanstandung nennt Datei/Zeile, Auswirkung, konkrete Verbesserung und Quelle.
6. **Abschlussbericht erstellen:** Findings nach Schweregrad, positive Nachweise, offene Risiken und ausgeführte Befehle nennen. Keine Freigabe erteilen, wenn ein Abschlusskriterium offen ist.

## Flutter-/Dart-Regeln

### Stil und Sprache

- Code MUSS mit `dart format` formatiert sein; Flusskontrollanweisungen MÜSSEN geschweifte Klammern verwenden. Zeilen SOLLTEN höchstens 80 Zeichen umfassen ([Effective Dart – Style](https://dart.dev/effective-dart/style)).
- Namen MÜSSEN Dart-Konventionen folgen: Typen `UpperCamelCase`, Dateien/Verzeichnisse/Packages `lowercase_with_underscores`, übrige Bezeichner `lowerCamelCase`. Präfixe, unnötige Abkürzungen und nicht-private führende Unterstriche SIND zu vermeiden ([Effective Dart – Style](https://dart.dev/effective-dart/style), [Effective Dart – Design](https://dart.dev/effective-dart/design)).
- Öffentliche APIs SOLLTEN präzise `///`-Dokumentation besitzen; Dokumentation MUSS Verhalten, Parameter, Rückgabewerte und Ausnahmen erklären, statt den Code nur zu wiederholen ([Effective Dart – Documentation](https://dart.dev/effective-dart/documentation)).
- Der Code SOLL kurz, lesbar und konsistent sein. `final`, unveränderliche Daten und Typinferenz SOLLEN bevorzugt werden, sofern sie die Absicht klarer machen ([Effective Dart](https://dart.dev/effective-dart)).
- Asynchroner Code SOLL `async`/`await` verwenden; Fehler DÜRFEN NICHT still verworfen werden. Fänge MÜSSEN gezielt sein und beim Weiterreichen `rethrow` verwenden ([Effective Dart – Usage](https://dart.dev/effective-dart/usage)).

### Flutter-Architektur

- Features MÜSSEN Verantwortlichkeiten trennen: Views/Widgets stellen dar, ViewModels behandeln UI-Logik, Repositories sind die Datenquelle der Wahrheit, Services kapseln externe APIs/Plugins ([Flutter-Architektur](https://docs.flutter.dev/app-architecture/guide)).
- Geschäftslogik DARF NICHT in Widgets liegen. Zulässig bleiben nur einfache Anzeige-, Layout-, Animations- und Routing-Entscheidungen; komplexe Logik gehört in ViewModels bzw. bei echter Komplexität in eine Domain-Schicht ([Flutter-Empfehlungen](https://docs.flutter.dev/app-architecture/recommendations)).
- Datenfluss MUSS möglichst unidirektional sein. Modelle SOLLTEN unveränderlich sein; Abhängigkeiten SOLLEN injiziert werden, damit Komponenten isoliert testbar bleiben ([Flutter-Empfehlungen](https://docs.flutter.dev/app-architecture/recommendations)).
- Neue Services, Repositories und ViewModels MÜSSEN Unit-Tests erhalten; Views MÜSSEN mit Widget-Tests abgedeckt werden, wenn sie Verhalten, Routing oder Abhängigkeitsinjektion enthalten. Fakes sind gegenüber schwer kontrollierbaren realen Abhängigkeiten zu bevorzugen ([Flutter-Empfehlungen](https://docs.flutter.dev/app-architecture/recommendations)).
- Der Agent MUSS `flutter_lints` bzw. die im Repository konfigurierte empfohlene Regelmenge respektieren. `dart analyze` MUSS ohne Fehler und Warnungen durchlaufen; Ausnahmen brauchen eine dokumentierte Begründung ([Dart-Linter](https://dart.dev/tools/linter-rules), [dart analyze](https://dart.dev/tools/dart-analyze)).

## Go-Regeln

- Go-Code MUSS mit `gofmt`/`go fmt` formatiert sein. Der Agent SOLL die Spracheigenschaften und Bibliothekskonventionen von Go verwenden, statt Muster aus Java/C++/C# zu übertragen ([Effective Go – Formatting](https://go.dev/doc/effective_go#formatting)).
- Paketnamen MÜSSEN kurz, kleingeschrieben und ohne Unterstriche oder MixedCaps sein. Namen SOLLEN präzise und idiomatisch sein; Export nur, wenn er Teil der öffentlichen API ist ([Effective Go – Names](https://go.dev/doc/effective_go#names)).
- Öffentliche Bezeichner MÜSSEN Go-Dokumentationskommentare erhalten; nicht-triviale private Typen/Funktionen SOLLTEN ebenfalls dokumentiert werden ([Effective Go – Commentary](https://go.dev/doc/effective_go#commentary), [Go Code Review Comments](https://go.dev/wiki/CodeReviewComments#doc-comments)).
- Funktionen SOLLEN kleine, klar abgegrenzte Verantwortlichkeiten haben. Interfaces SOLLEN dort definiert werden, wo sie gebraucht werden, und nicht vorsorglich jede konkrete Implementierung abstrahieren ([Effective Go – Interfaces](https://go.dev/doc/effective_go#interfaces)).
- Fehler MÜSSEN explizit behandelt, zurückgegeben oder mit Kontext versehen werden. Fehler DÜRFEN NICHT über `_` verworfen werden; `panic` ist NICHT für normale Fehlerbehandlung zulässig ([Effective Go – Errors](https://go.dev/doc/effective_go#errors), [Go Code Review Comments – Handle Errors](https://go.dev/wiki/CodeReviewComments#handle-errors)).
- Fehlertexte SOLLEN kleingeschrieben und ohne abschließende Interpunktion sein. Goroutine-Lebensdauern MÜSSEN nachvollziehbar sein; Leaks, unkontrollierte Parallelität und Data Races sind Blocker ([Go Code Review Comments](https://go.dev/wiki/CodeReviewComments#error-strings), [Go Code Review Comments – Goroutine Lifetimes](https://go.dev/wiki/CodeReviewComments#goroutine-lifetimes)).
- Tests MÜSSEN mit `go test ./...` laufen; bei konkurrierendem Code ist `go test -race ./...` zu verwenden, sofern das Projekt dies unterstützt. Statische Prüfungen wie `go vet ./...` und projektseitig konfigurierte Linter SOLLEN ohne Befund laufen.

## OWASP-Regeln für Web-, Mobile- und API-Code

OWASP Top 10 ist ein Bewusstseins- und Priorisierungsinstrument, kein vollständiger Sicherheitsnachweis. Für Web/API-Anforderungen ist ASVS 5.0.0 die verbindliche Baseline; für mobile Client-Sicherheit ist MASVS anzuwenden; WSTG liefert versionierte Testfälle ([ASVS 5.0.0](https://asvs.owasp.org/), [MASVS](https://mas.owasp.org/MASVS/), [WSTG v4.2](https://wstg.owasp.org/v4.2/)).

- **Authentifizierung und Autorisierung:** Jeder geschützte Endpunkt MUSS Authentifizierung und serverseitige Autorisierung prüfen. Objekt-, Property- und Funktionsberechtigungen MÜSSEN getrennt geprüft werden; niemals nur IDs oder Client-Zustand vertrauen ([OWASP API Top 10 2023](https://api-security.owasp.org/editions/2023/en/0x03-introduction/), [ASVS 5.0.0](https://asvs.owasp.org/)).
- **Eingaben und Ausgaben:** Externe Eingaben MÜSSEN syntaktisch und semantisch validiert, Größenlimits unterworfen und kontextgerecht ausgegeben/encodiert werden. SQL-, Shell-, Template- und ähnliche Injection-Pfade MÜSSEN durch parametrisierte APIs bzw. sichere Abstraktionen verhindert werden ([OWASP Top 10:2025](https://top10.owasp.org/2025/), [ASVS 5.0.0](https://asvs.owasp.org/)).
- **Secrets und Kryptografie:** Secrets, Tokens und private Schlüssel DÜRFEN NICHT im Quelltext, in Logs, Testdaten oder App-Bundles landen. Kryptografie MUSS etablierte, aktuelle Bibliotheken und sichere Schlüssel-/Nonce-Verwaltung verwenden; eigene Kryptografie ist unzulässig ([ASVS 5.0.0](https://asvs.owasp.org/), [OWASP MASVS](https://mas.owasp.org/MASVS/)).
- **Transport und Sitzungen:** Sensible Daten MÜSSEN über abgesicherte Transportkanäle übertragen werden. Tokens, Cookies, Sitzungen, CORS, Redirects und Cache-Verhalten MÜSSEN explizit geprüft werden; Fehlermeldungen DÜRFEN keine internen Details preisgeben ([WSTG v4.2](https://wstg.owasp.org/v4.2/4-Web_Application_Security_Testing/04-Authentication_Testing/), [ASVS 5.0.0](https://asvs.owasp.org/)).
- **Ressourcen und Geschäftslogik:** APIs MÜSSEN Rate-/Größen-/Timeout-Limits, sichere Pagination und Missbrauchsschutz für teure oder sensible Geschäftsabläufe besitzen. SSRF, unkontrollierte externe API-Aufrufe und unsichere Deserialisierung sind explizit zu prüfen ([OWASP API Top 10 2023](https://api-security.owasp.org/), [WSTG v4.2](https://wstg.owasp.org/v4.2/4-Web_Application_Security_Testing/10-Business_Logic_Testing/)).
- **Mobile Flutter-Anwendungen:** Der Client MUSS nach MASVS geprüft werden; lokale Speicherung, Backup, Logging, Plattformkanäle, Deep Links, Zertifikatsprüfung und Umgang mit personenbezogenen Daten sind einzubeziehen. Remote-Endpunkte fallen nicht automatisch unter MASVS und MÜSSEN zusätzlich nach ASVS/API Top 10 geprüft werden ([MASVS – Nutzung und Geltungsbereich](https://mas.owasp.org/MASVS/03-Using_the_MASVS/), [MASVS – Assessment](https://mas.owasp.org/MASVS/04-Assessment_and_Certification/)).
- **Supply Chain und Betrieb:** Abhängigkeiten MÜSSEN inventarisiert, auf bekannte Schwachstellen geprüft und auf das notwendige Minimum beschränkt werden. Sicherheitsrelevante Ereignisse MÜSSEN angemessen geloggt und alarmierbar sein, ohne Secrets oder unnötige personenbezogene Daten zu protokollieren ([OWASP Top 10:2025](https://top10.owasp.org/2025/), [OWASP WSTG – Testing Framework](https://wstg.owasp.org/latest/03-The_OWASP_Testing_Framework/0-The_Web_Security_Testing_Framework/)).

## Review-Checkliste

- [ ] Der Scope und die betroffenen Daten-/Kontrollflüsse sind verstanden.
- [ ] Keine Blocker, Regressionen, unbehandelten Fehler oder unbegründeten Ausnahmen gefunden.
- [ ] Flutter/Dart: Formatierung, Lints, Architekturgrenzen, Immutability, Fehlerbehandlung und Tests geprüft.
- [ ] Go: `gofmt`, Namen, Kommentare, Interfaces, explizite Fehlerbehandlung, Goroutine-Lebensdauer und Tests geprüft.
- [ ] Web/API/Mobile: Authentifizierung, Autorisierung, Eingabevalidierung, Output-Encoding, Secrets, Kryptografie, Transport, Sitzungen, Limits, Logging und Abhängigkeiten geprüft.
- [ ] OWASP-Baseline passend zum Scope ausgewählt: ASVS, MASVS, API Top 10, Top 10 und/oder WSTG.
- [ ] Relevante Tests/Analysen ausgeführt und Ergebnis im Review festgehalten.
- [ ] Jede Sicherheitsanforderung ist mit einer offiziellen Quelle oder einer konkreten versionierten Anforderung verknüpft.

## Abschlusskriterien

Eine PR darf erst als bestanden/freigegeben gelten, wenn:

1. alle Blocker und hohen Findings behoben oder ausdrücklich vom zuständigen Owner akzeptiert sind;
2. die relevante Formatierung, statische Analyse und Test-Suite erfolgreich gelaufen ist;
3. alle geänderten öffentlichen Schnittstellen und Datenflüsse nachvollziehbar dokumentiert sind;
4. für Sicherheitsänderungen die passende OWASP-Baseline und die geprüften Kontrollbereiche genannt sind;
5. keine Secrets, Debug-Ausgaben, unsicheren Defaults oder unbegrenzten Ressourcenpfade eingeführt wurden;
6. verbleibende Restrisiken, Ausnahmen und nicht ausgeführte Prüfungen im PR transparent festgehalten sind.

## Quellen und Versionshinweise

Die Richtlinie basiert ausschließlich auf offiziellen Primärquellen. Bei OWASP werden versionierte Links verwendet, wenn der Inhalt als Review-Nachweis zitiert wird. `Effective Go` ist weiterhin die offizielle Kernreferenz, wird aber durch die aktuell gepflegten offiziellen [Go Code Review Comments](https://go.dev/wiki/CodeReviewComments) ergänzt. Vor sicherheitskritischen Freigaben MUSS geprüft werden, ob eine neuere stabile Version der jeweiligen OWASP-Norm veröffentlicht wurde.

- [Effective Dart](https://dart.dev/effective-dart)
- [Dart Style Guide](https://dart.dev/effective-dart/style)
- [Dart Documentation Guide](https://dart.dev/effective-dart/documentation)
- [Dart Usage Guide](https://dart.dev/effective-dart/usage)
- [Dart Analyzer](https://dart.dev/tools/dart-analyze) und [Dart Linter Rules](https://dart.dev/tools/linter-rules)
- [Flutter App Architecture Guide](https://docs.flutter.dev/app-architecture/guide) und [Recommendations](https://docs.flutter.dev/app-architecture/recommendations)
- [Effective Go](https://go.dev/doc/effective_go)
- [Go Code Review Comments](https://go.dev/wiki/CodeReviewComments)
- [OWASP ASVS 5.0.0](https://asvs.owasp.org/)
- [OWASP Top 10:2025](https://top10.owasp.org/2025/)
- [OWASP API Security Top 10:2023](https://api-security.owasp.org/editions/2023/en/0x03-introduction/)
- [OWASP Mobile Application Security / MASVS](https://mas.owasp.org/)
- [OWASP Web Security Testing Guide v4.2](https://wstg.owasp.org/v4.2/)
