# Rauchfrei · Erster iPhone-Entwurf

Native SwiftUI-App für iOS 17 und neuer, ohne externe Abhängigkeiten. Projekt in Xcode öffnen, das Schema **P01** und einen iPhone-Simulator wählen, dann **Run**. Der Bundle-Identifier ist nur für den Prototyp bestimmt.

## Gemeinsames Review

1. Unter **Hilfsmittel** „Wasser trinken“ mit dem Tropfensymbol anlegen.
2. Unter **Situationen** „Kaffeepause“ mit Ziel 2 anlegen. Die Schwierigkeit ist an den ausgefüllten Sternen erkennbar. Auf der **Übersicht** oder unter **Situationen** per Haken oder Wischgeste einen Erfolg bestätigen. Auf der Übersicht wandert beim Abschluss ein Stern zum Levelbalken; bei reduzierter Bewegung aktualisiert sich der Balken direkt. Die Meldung samt Rückgängig verschwindet nach fünf Sekunden. Bei zwei Erfolgen endet die erste Runde; die dritte Wiederholung gibt 4 statt 5 Punkte. Ein geändertes Ziel zählt nur die Erfolge der aktuellen Stufe. Ohne Ziel gibt es keinen weiteren Stufenwechsel. Bereits verbuchte Punkte bleiben erhalten.
3. Nach links wischen und **Archivieren** wählen. Im Archiv prüfen, dass das Ziel erhalten bleibt, und den Eintrag wiederherstellen. Beim endgültigen Löschen werden auch die zugehörigen Erfolge und Punkte entfernt.
4. Unter **Belohnungen** eine eigene Belohnung mit einer oder mehreren Schwierigkeitsbedingungen anlegen. Es zählen nur bestätigte Situationserfolge nach dem Speichern der Belohnung. Beim Erreichen erscheint `Einlösen`; erst die Bestätigung verschiebt die Belohnung nach **Erreicht**. Unter **Körper-Meilensteine** kann jeder relevante Zeitpunkt mit einer persönlichen Belohnung benannt werden. Unbenannte Meilensteine werden nach Erreichen nur noch ausgegraut angezeigt.
5. Über **Übersicht → Rauchfrei-Start wählen** ein Datum vor genau sieben Kalendertagen, fertige Zigaretten, 10 pro Tag, 20 pro Packung und 8 Euro pro Packung eingeben. Erwartet: 28 Euro geschätzte Ersparnis in der Übersicht. Unter **Mein Körper** sind Tag 1, 3 und 7 als Zeitmarken erreicht. Zum Vergleich in der **Konfiguration** eine E-Zigarette als früheres Produkt wählen: Nur allgemeine Entzugs- und Symptommarken werden angezeigt. Die Haken bestätigen ausschließlich verstrichene Tage, keine persönliche Erholung. Durch das spätere Eintragen des Startdatums entstehen keine rückwirkenden Auszeichnungen.
6. App in den Hintergrund schicken und erneut öffnen. Neue Auszeichnungen erscheinen einmalig nach **Ansehen** oder **Schließen**. Unter **Konfiguration → Mitteilungen** lassen sich lokale Hinweise einschalten. Auf einem iPhone Berechtigung, Zustellung im Hintergrund und Abbruch ausstehender Hinweise beim Ausschalten oder Neustart prüfen. Auf dem Sperrbildschirm stehen keine Verbrauchsdaten oder konkreten Auszeichnungen.
7. **Konfiguration → Neu starten** lässt ein neues Datum und den früheren Verbrauch wählen. Erst mit der Bestätigung werden bisherige Erfolge, Belohnungszähler, Einlösungen und bisherige Feiermarkierungen zurückgesetzt. Auszeichnungen und Zeitboni beginnen erst mit nach dem Neustart erreichbaren Zielen. Situationen, Hilfsmittel und Belohnungsdefinitionen bleiben erhalten. Die Hilfsmittelzählung berücksichtigt bestätigte Erfolge im Verlauf und fällt bei Rückgängig oder Entfernen eines Erfolgs entsprechend.
8. Beim Löschen eines Hilfsmittels oder einer Situation prüfen, dass die Bestätigung direkt unter dem ausgewählten Eintrag eingeblendet wird. App beenden und neu öffnen. Zustand, Flugmodus, größere Schrift, VoiceOver und „Bewegung reduzieren“ prüfen. Über **Datenschutz** auf der **Übersicht** oder in der **Konfiguration** lassen sich alle Einträge zurücksetzen. Es gibt keine Geräteübernahme oder Sicherung.

## Langzeitbalance

- **Level:** Der erste Aufstieg kostet 10 Punkte, danach je 2 mehr bis maximal 40. Bestehende Punkte bleiben erhalten, angezeigte Level werden mit der neuen Kurve berechnet.
- **Zeit und Situationen:** Ab der dritten vollen Woche bringen Wochen ohne Auszeichnung 5 zusätzliche Punkte. Der Bonus läuft auch nach dem ersten Jahr weiter. Situationen beschleunigen den Aufstieg mit sinkenden Punkten je Zielrunde, sind aber keine Voraussetzung. Ein tägliches Punktelimit ist nicht aktiv.
- **Belohnungen:** Situationsbelohnungen benötigen genau definierte Erfolge nach ihrem Speichern. Körperbelohnungen folgen der produktspezifischen Zeitachse und sind nur nach Benennung einlösbar. Einlösen verändert die Punkte nicht.

## Sparschätzung und Quellen

Pro Durchgang kann eine Produktart erfasst werden. Die Schätzung rechnet volle Kalendertage × tägliche Einheiten × Kaufpreis ÷ Einheiten pro Kauf. Für Selbstgedrehte zählen auch Papier und Filter; für Vapes sind Bruchteile eines Geräts oder Pods pro Tag möglich. Ohne Kaufdaten gibt es keine Sparschätzung. Ersatzprodukte, Preisänderungen und Mischkonsum werden nicht eingerechnet.

Die Gesundheitsansicht verlinkt [WHO](https://www.who.int/news-room/questions-and-answers/item/tobacco-health-benefits-of-smoking-cessation), den [Evidenzbericht des Surgeon General](https://www.hhs.gov/sites/default/files/2020-cessation-sgr-full-report.pdf), die [Kohortenstudie von Duncan et al.](https://doi.org/10.1001/jama.2019.10298), die [Übersichtsarbeit von Hughes](https://doi.org/10.1080/14622200701188919), das [National Cancer Institute](https://www.cancer.gov/about-cancer/causes-prevention/risk/tobacco/withdrawal-fact-sheet) und die [CDC zum Dampfstopp](https://www.cdc.gov/tobacco/e-cigarettes/quitting.html). Die Zeitspannen zur körperlichen Erholung gelten für den Zigarettenstopp und stellen keine persönliche Prognose dar.

## Automatisierte Prüfungen

```sh
swift test
xcodebuild -project P01.xcodeproj -scheme P01 \
  -destination 'platform=iOS Simulator,name=iPhone 17' \
  -derivedDataPath .build/ios -parallel-testing-enabled NO test
```

Falls der iPhone-17-Simulator nicht installiert ist, einen vorhandenen Simulator einsetzen. Der UI-Test verwendet einen getrennten Speicher im App-Container. Die Fachtests laufen auch direkt auf dem Mac.

Der Entwurf ist nicht für die öffentliche Einreichung bestimmt. Die offenen Schritte stehen in [APP-STORE.md](APP-STORE.md).