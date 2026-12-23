# TestFlight und App-Store-Vorbereitung

## Build

- App: DurchZug
- Version: 0.8.0
- Build: 12
- Bundle-ID: `de.durchzug.app`
- Team-ID: `6M5JJTRPN7`
- Plattform: iPhone, iOS 17+
- Kategorie: Gesundheit und Fitness
- Preis: kostenlos
- Tracking, Werbung, Accounts, Analytics und externe SDKs: nicht vorhanden
- Verschlüsselung: nur iOS-Standard-/Plattformfunktionen; kein eigener nicht-ausgenommener Verschlüsselungscode

Archivbefehl:

```sh
xcodebuild -project P01.xcodeproj -scheme P01 \
  -configuration Release \
  -destination 'generic/platform=iOS' \
  -archivePath "$PWD/.build/TestFlight/DurchZug-0.8.0.xcarchive" \
  -allowProvisioningUpdates archive
```

Build 10 liegt unter `.build/TestFlight/DurchZug-0.8.0-10.xcarchive` und wurde am 21. Dezember 2026 erfolgreich zu App Store Connect hochgeladen. Build 11 liegt unter `.build/TestFlight/DurchZug-0.8.0-11.xcarchive` und wurde am 23. Dezember 2026 verarbeitet. Build 12 wurde am 23. Dezember 2026 aus `.build/TestFlight/DurchZug-0.8.0-12.xcarchive` erfolgreich zu App Store Connect hochgeladen und von Apple zur Verarbeitung angenommen. Er ist ein neuer, unveränderlicher Upload für dieselbe Version 0.8.0 und enthält zusätzlich das Verschieben per Drag and Drop. Die interne TestFlight-Gruppe erhält den neuen Build automatisch.

Das IPA kann in Xcode Organizer oder Transporter an App Store Connect hochgeladen werden, sobald der App-Datensatz, die aktiven Verträge und die externen Metadaten vollständig sind. Dieser Schritt gehört dem Apple-Kontoinhaber; einen Upload sollte nie ohne bestätigten App-Datensatz oder mit fremden Zugangsdaten durchführen.

## App Store Connect

1. App mit Name `DurchZug`, Primärsprache Deutsch und der Bundle-ID anlegen.
2. Primäre Kategorie `Gesundheit und Fitness`, kostenlose Preisstufe und gewünschte Länder auswählen.
3. Altersfragebogen nach den tatsächlichen Inhalten beantworten; Tabakbezug und gesundheitliche Informationen nicht auslassen.
4. Datenschutzangaben mit `Keine Daten erfasst` einreichen, sofern der finale Upload weiterhin keine Daten an den Entwickler oder Dritte sendet.
5. Export-Compliance mit `ITSAppUsesNonExemptEncryption = NO` bestätigen.
6. Öffentliche Support-URL `https://RouvenProbst.github.io/durchzug-app/support/` und Datenschutzerklärungs-URL `https://RouvenProbst.github.io/durchzug-app/privacy/` hinterlegen. Vor Einreichung beide Seiten öffentlich im Browser öffnen und den HTTP-Status prüfen.
7. Rechtsinhaber, Anbietername und DSA-Händlerstatus im Apple-Konto prüfen.
8. Review-Kontaktdaten und den tatsächlichen Rechteinhaber der Marke, Texte, Quellen und App-Assets bestätigen.

## Deutsche Produktseitendaten

**App-Name:** DurchZug

**Untertitel:** Rauchfrei im Alltag

**Kurzbeschreibung:**
DurchZug begleitet deinen rauchfreien Alltag mit Situationen, Hilfsmitteln, persönlichen Belohnungen und einer verständlichen Körper-Zeitleiste.

**Beschreibung:**
DurchZug hilft dir, deinen rauchfreien Alltag übersichtlich zu organisieren. Erfasse typische Situationen, bestätige bestandene Momente und lege persönliche Belohnungen fest.

- Deine Daten bleiben ausschließlich auf deinem iPhone.
- Eigene Situationen und Hilfsmittel
- Persönliche Belohnungen nach echten Erfolgen
- Zeitmarken zu typischen Körper- und Entzugsveränderungen
- Getrennte Zeitachsen für Zigaretten, Tabaksticks und E-Zigaretten
- Geschätzte Ersparnis aus selbst eingegebenen Verbrauchs- und Kostendaten
- Lokale, optionale Erinnerungen an neue Meilensteine
- Kein Account, keine Werbung, kein Tracking

Die App ist ein persönliches Tagebuch und keine medizinische Diagnose, Therapie oder Garantie für individuelle Veränderungen. Quellen und Grenzen sind in der App ausgewiesen.

**Keywords-Vorschlag:**
`rauchfrei,nichtraucher,rauchen,zigarette,entzug,gesundheit,streak,fortschritt,belohnung`

**Copyright:**
Vor Einreichung vom tatsächlichen Rechteinhaber einsetzen, beispielsweise `© 2026 <Rechteinhaber>`.

## Review-Hinweise

- Es ist kein Login oder Testkonto erforderlich.
- Beim ersten Start erscheint die Übersicht. Unter `Übersicht > Rauchfrei-Start wählen` kann ein beliebiges vergangenes Datum eingegeben werden.
- Daten aus vollständig lokaler Nutzung bleiben im App-Container und werden nicht auf einen Server übertragen.
- Es werden keine Nutzeridentitäten, Kontakte, Standortdaten, HealthKit-Daten oder Zahlungsdaten verwendet.
- Lokale Benachrichtigungen sind optional und werden erst nach Zustimmung des Nutzers geplant.
- Die Gesundheitsansicht markiert ausschließlich vergangene Zeit; sie misst oder bewertet den Körper nicht.
- Rückdatierte Starts erzeugen Zeitmarken, aber keine rückwirkenden Auszeichnungen oder Situationserfolge.
- `Konfiguration > Datenschutz > Alle lokalen Daten löschen` entfernt alle persönlichen Einträge.
- Die angezeigten Gesundheitsinformationen enthalten Quellen und weisen ausdrücklich darauf hin, dass keine individuelle Prognose oder medizinische Beratung erfolgt.

## TestFlight-Notizen für Build 12

Neu in Build 12: Situationen, Hilfsmittel und Belohnungen können über `Sortieren` per Drag and Drop dauerhaft neu angeordnet werden. Außerdem enthält der Build die selbst gewählten Startsterne für Situationen, dokumentierbare Rückschläge mit Erhalt oder Neustart sowie ein kompakteres Layout für kleine iPhones.

Für TestFlight wurde eine interne Testergruppe angelegt. Die vier Pflichtscreenshots in 1206×2622 sind unter `AppStore/Screenshots/6.1-inch` verfügbar und in App Store Connect für das mittlere Dynamic-Island-iPhone eingespielt.

Diese Beta enthält die neue Übersicht mit Rauchfrei-Status, Streak, Fortschritt und Levelring sowie die überarbeitete Belohnungsansicht. Pfeil und Schrift im Fortschrittsbutton wurden für eine bessere horizontale Ausnutzung vergrößert. Körperspezifische Meilensteine unterscheiden verbrennbare Produkte, Tabaksticks und E-Zigaretten. Situationsbelohnungen zählen nur Erfolge nach dem Speichern und werden beim Neustart zurückgesetzt. Rückdatierte Startdaten vergeben keine alten Auszeichnungen.

Schwerpunkt des Tests: Startdatum, Produktwahl, Situationserfolge, Einlösen mit Bestätigung, Neustart, Datenschutz-Löschung, Dynamic Type, VoiceOver und optionale Mitteilungen.

## Noch zwingend extern zu erledigen

- Öffentliche Support- und Datenschutz-URLs mit dem tatsächlichen Verantwortlichen.
- App Store Connect-Datensatz, Händlerstatus, Altersfragebogen und Datenschutzformular.
- Namens- und Markenprüfung für `DurchZug` sowie Rechte an allen Assets.
- Screenshots für die gewählten iPhone-Größen.
- Review-Kontakt und Kontaktadresse.
- Medizinische und juristische Fachprüfung der deutschen Gesundheits-, Haftungs- und Datenschutzaussagen für die geplanten Länder.
- Endgültige App-Review-Einreichung und Veröffentlichung erfolgen nur durch den Apple-Kontoinhaber bzw. eine bevollmächtigte Person.
