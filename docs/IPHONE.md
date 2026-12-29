# Hear Every Voice auf einem anderen Mac weiterentwickeln

Stand der Übergabe ist **6.0.0 (Build 11)**. Der Branch heißt `flux`. Die native App liegt unter `ios/`. Die Web-App unter `app/` und die [Hörproben](../prototypes/) laufen unabhängig davon.

## Erster Start auf dem Mac

1. Xcode installieren und einmal öffnen. Bei Bedarf in den Xcode-Einstellungen eine iOS-Simulatorlaufzeit installieren. Für die Übergabe wurden Xcode 26.4 und iOS 26.4 verwendet. Das Deployment Target ist iOS 17.0.
2. Im Terminal in den gewünschten Projektordner wechseln. Beim ersten Mal das Repo klonen.

   ```sh
   git clone --branch flux https://github.com/Fliegenbart/heareveryvoice.git
   cd heareveryvoice
   open ios/HearEveryVoice.xcodeproj
   ```

   Bei einem vorhandenen Klon erst `git status` prüfen und eigene Änderungen sichern. Dann `git switch flux` und `git pull --ff-only origin flux` ausführen. Für spätere Änderungen in Codex den ganzen Ordner `heareveryvoice` als Arbeitsbereich öffnen.

3. In Xcode das Schema **HearEveryVoice** und einen iPhone-Simulator wählen. **⌘R** startet die App, **⌘U** führt die Tests aus. Der native Build benötigt weder npm noch einen Server. Ressourcen, App-Icon, C-Code und das gemeinsam genutzte Xcode-Schema sind eingecheckt.
4. Unter **Bach → Hörtest → Am Andante ausprobieren** die Bedienung prüfen. Die vier Proberunden verbrauchen keine Prüfstellen. Unter **Ausgangsmessung** zählt schon der erste Ton einer neuen Fuge als gehört.

## Ein Update auf dasselbe iPhone bringen

Mit der bisherigen Apple-Entwicklerkennung in Xcode anmelden. Das iPhone verbinden, entsperren und bei Bedarf die Kopplung bestätigen. Im Target **HearEveryVoice → Signing & Capabilities** automatisch signieren lassen und dasselbe Entwicklungsteam wie bisher auswählen. Das Gerät als Ziel auswählen und **⌘R** drücken.

**Die vorhandene App auf dem iPhone behalten.** Für ein Update die Bundle-ID `de.fliegenbart.heareveryvoice.prototype` und das bisherige Team beibehalten. Bei einem Signierfehler zuerst Team, Zugriffsrechte und Entwicklungsprofil kontrollieren. Die App speichert die Hörhistorie und den Kursstand lokal in UserDefaults. Eine Neuinstallation nach Löschen kann diese Daten verlieren. Ein anderer Simulator hat seine eigene Historie.

Zertifikate, Schlüssel, Geräteprofile und persönliche Ergebnisse gehören nicht ins öffentliche Repo. Beim Wechsel zwischen Macs vor dem Push mit `git diff --cached` prüfen, dass keine lokale Teamwahl übernommen wird. Für einen Push muss der zweite Mac für GitHub Schreibzugriff auf das Repo haben.

## Wo Änderungen hingehören

Die folgenden Pfade beginnen unter [ios/HearEveryVoice](../ios/HearEveryVoice/).

| Bereich | Einstieg |
|---|---|
| App und Navigation | `App.swift`, `BachHome.swift`, `BachRoom.swift` |
| Bach-Lehrgang und Hörstunden | `BachCourse.swift`, `BachSession.swift`, `TrioStudy.swift`, `TrioRoom.swift` |
| Hörtest und Verlauf | `ExamBook.swift`, `ExamSession.swift`, `ExamScreen.swift`, `ExamAnswers.swift`, `ExamProfile.swift` |
| Fingerführung | `ExamPad.swift`, `ConductAnalysis.swift`, `BachBoard.swift` |
| Klangerzeugung und Mikrofon | `Pipes.c`, `Pipes.h`, `ListeningPlayer.swift`, `Sound.swift`, `Playback.swift` |
| Repertoire und Aufgaben | `Resources/Library.json`, `BachCourse.json`, `Questions.json`, `Exams.json` |

Neue Quelldateien und Ressourcen in Xcode auch dem passenden Target zuordnen. In diesem Projekt führt die Datei `project.pbxproj` die Mitglieder der Targets explizit auf.

### Was beim Weiterentwickeln wichtig ist

- Die 20 Prüfstücke bleiben vom Übungsrepertoire getrennt. Beim Start speichert die App die Begegnung mit der Stelle. Vertraute oder abgebrochene Stellen bleiben ohne Wertung. Die bisherigen Kennungen und die Zuordnung der Messrunden bei Änderungen erhalten oder migrieren.
- Bei Freeze zählt ein gemeinsamer Treffer nur für drei richtige Verläufe in einem Durchgang. Die Auswertung trennt Gehör, Gesang und Fingerführung. Zwei richtige Antworten ergeben keinen gemeinsamen Treffer.
- Der Zwei-Finger-Start misst die Dauer des gemeinsamen Kontakts. Bewegung während des Auflegens darf den Start nicht verschieben.
- Wichtige Speicherschlüssel sind `bach.v5.course`, `bach.v5.journal`, `bach.trio.528.v1`, `bach.held.v1` und `bach.transfer.v6.1`. Für die Gesangsanalyse bleibt das Mikrofonsignal auf dem Gerät.

## Reproduzierbare Prüfungen

Vom Repo-Stamm aus starten. Bei Bedarf den Simulatornamen an ein vorhandenes Gerät anpassen. Das Beispiel legt die Build-Dateien in einem neuen lokalen Verzeichnis ab.

```sh
BUILD_DIR="$(mktemp -d /private/tmp/hear-verify.XXXXXXXX)" &&
xcodebuild -project ios/HearEveryVoice.xcodeproj -scheme HearEveryVoice \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' \
  -derivedDataPath "$BUILD_DIR" -parallel-testing-enabled NO test
```

**Wenn CodeSign „resource fork, Finder information, or similar detritus not allowed“ meldet**, prüfe den Speicherort von Derived Data. Synchronisationsdienste können erzeugte App- und Testpakete mit zusätzlichen Finder-Metadaten versehen. In Xcode unter **Settings → Locations → Derived Data** den lokalen Standardpfad wählen oder im Terminal den Befehl oben verwenden. Das Projekt selbst kann im bisherigen Ordner bleiben.

Bei Build 11 bestanden 45 Tests. Der separate UI-Test `BachFlow/testExam` prüfte alle vier Proberunden, die Zwei-Finger-Geste, die erste gewertete Antwort und den Wiedereinstieg nach einem Neustart. Dafür einen Simulator ohne bisherige Hörtest-Daten verwenden. Die [Anleitung für UI-Tests](../ios/README.md#optionale-ui-prüfung) zeigt den temporären Aufbau mit Ruby und der Bibliothek `xcodeproj`. Für den gezielten Lauf die Option `-only-testing:TouchChecks/BachFlow/testExam` ergänzen.

Die folgenden Befehle sind nur für die Arbeit an den Noten und Aufgaben nötig. Sie schreiben die jeweiligen JSON-Dateien neu. Vorher eigene Änderungen sichern und anschließend den Diff prüfen.

```sh
cd ios
python3 Checks/Encode528.py
python3 Checks/Encode847.py
node Checks/MakeCourse.js
python3 Checks/MakeLessons.py
python3 Checks/EncodeTrials.py
git diff -- HearEveryVoice/Resources
```

Die [ausführliche Dokumentation](../ios/README.md) enthält Quellen, Bilder, Audioprüfungen und die bisherigen Lernziele. Für den nächsten Praxistest auf dem iPhone bieten sich Conduct Blind mit zwei echten Fingern und Surprise mit Gesang in einer Proberunde an. Die automatisierten Tests können weder die akustischen Bedingungen noch den persönlichen Lernfortschritt beurteilen.
