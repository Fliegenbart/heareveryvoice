# Übergabe an Claude Code

Diese Übergabe beschreibt die Web-App. Für die native iPhone-App gibt es eine [eigene Übergabe mit Xcode-Anleitung](IPHONE.md).

Stand: 28. Dezember 2026

## Was es ist

Hear Every Voice trainiert mehrstimmiges Hören mit echter Musik. Zielgruppen sind Chöre, Organisten, Musikstudenten und interessierte Hobbymusiker. Die App soll verkauft werden. Sie ist auf Englisch und hieß bis Dezember 2026 „Polyphon“.

## Was fertig ist

- Acht Übungen mit je zehn Stufen, die sich an das Können anpassen
- 64 Stücke mit zwei bis vier Stimmen, Notenbild auf echtem Liniensystem
- Listening Room: Stimmen hervorheben, stummschalten, aussetzen lassen, Tempo ändern
- Singen mit Mikrofon: einzelner Ton oder ganze Stimme gegen die anderen
- Einstieg nach Zielgruppe, Lernstand, Einstellungen, Stimmungen und Kammertöne

## Was geprüft ist

- 32.000 erzeugte Aufgaben ohne Fehler (`npm test`)
- Alle Übungen und Stücke für alle vier Zielgruppen im Browser, am Desktop und bei 375 px Breite
- Singen mit künstlichen Stimmen, Übernahme alter Lernstände, Zurücksetzen, Tastatur, Stimmung aller Instrumente
- `tools/scores/extract.sh` erzeugt `scores.json` aus den Quellen Byte für Byte gleich
- `tools/sounds/build.py` erzeugt gleich gestimmte und gleich laute Klangdateien, einzelne Einsätze können um wenige Millisekunden abweichen

## Was noch niemand geprüft hat

- **Klang:** Bisher hat kein Mensch bewertet, ob Instrumente, Lautstärken und Tempi gut klingen.
- **Echte Stimmen:** Mikrofon, Verzögerung und Kopfhörer auf echten Geräten, besonders iPhone mit Bluetooth. Der Ausgleich der Verzögerung steht in `singPart()` in `app.js`.
- **Safari und Firefox:** Getestet wurde nur Chrome.
- **Schwierigkeit:** Ob die zehn Stufen für Anfänger und Profis passen, zeigen erst echte Nutzer.
- **Recht:** Lizenzen (`THIRD_PARTY.md`) und der Name. Eine kurze Websuche fand keine App mit diesem Namen, das ersetzt keine Markenrecherche.

## Nächste Schritte

1. Mit echter Stimme auf iPhone, Android und Mac testen, Fehler beheben.
2. Drei bis fünf Leute aus Chor und Orgel ausprobieren lassen und zuschauen, wo sie hängen bleiben.
3. Eigene Webadresse mit HTTPS. `app/` lässt sich unverändert als statische Seite ausliefern.
4. Offline-Fähigkeit und Installation auf dem Homescreen: Web-App-Manifest, Icons, Service Worker. Das Icon zeichnet bisher `icon()` in `app.js`.
5. Eigene Konten und Abgleich zwischen Geräten. Heute liegt der Lernstand nur im Browser, der Abgleich läuft nur innerhalb von Claude.
6. Bezahlung, danach App Stores.
7. Impressum, Datenschutzerklärung, Nutzungsbedingungen.

## Entscheidungen, die noch offen sind

- Was ist kostenlos, was kostet Geld?
- Zuerst Einzelnutzer oder zuerst ganze Chöre mit Gruppenlizenz?
- Welche Firma betreibt die App?
- Sollen Chorleiter eigene Stücke hochladen können? Das wäre stark, bringt aber Fragen zum Urheberrecht mit.
