# Hear Every Voice für iPhone · Version 6.0.0 (11)

## Hörtest · Kann ich drei Stimmen bei einem neuen Stück verfolgen?

Öffne **Bach → Hörtest**. Probiere die vier Aufgaben zuerst am vertrauten Andante aus. Diese Proberunden sind beliebig wiederholbar. **Ausgangsmessung** öffnet die Anleitung zur ersten Aufgabe. Erst mit dem Start der Musik wird die neue Stelle verbraucht. Für Conduct Blind beginnt die Wiedergabe mit beiden Fingern auf der Fläche.

| Aufgabe | So geht es | Was zählt |
|---|---|---|
| Freeze | Die Musik hält an. Wähle für jede Stimme die letzten zwei Tonhöhenwechsel, etwa ↗ ↘. Tonwiederholungen überspringst du. | Ein gemeinsamer Treffer erfordert drei richtige Verläufe in genau diesem Durchgang. Einzelstimmen stehen separat im Verlauf. |
| Missing Voice | Erst erklingt die ganze Stelle, dann dieselbe Stelle mit einer Lücke. Führe die fehlende Linie innerlich zu Ende. | Stimme und Schlussverlauf müssen stimmen. |
| Surprise | Erst nach dem Hören wird eine Stimme genannt. Sing drei Töne auf „la“ und wähle den Verlauf. | Die Hörantwort zählt separat. Auf Wunsch bewertet das Gerät zusätzlich beide gesungenen Intervalle, unabhängig von der Oktave. |
| Conduct Blind | Lege links den Bass und rechts die Oberstimme an. Bewege beide Finger ohne Führung und beantworte dann die Frage zur Mitte. | Die App zeigt die Beurteilung der beiden Hände, die Mittelstimme und das gemeinsame Ergebnis getrennt. |

Du hörst Orgel ohne räumliche Trennung oder Hervorhebung. Nach der Abgabe kannst du Stimmen einzeln und zusammen nachhören. Mit **Kenne ich schon** schließt du ein bekanntes Werk vor der Auswertung aus. Unterbrechungen bleiben ebenfalls ohne Wertung. Einmal angespielte Prüfstellen sind für spätere Messungen gesperrt.

| Einstieg | Surprise | Conduct Blind |
|---|---|---|
| ![Übersicht](Preview/v6-Hoertest.jpg) | ![Gesangsaufgabe](Preview/v6-Surprise.jpg) | ![Beide Finger](Preview/v6-Conduct.jpg) |

### Die vier Messrunden

Die erste gewertete Antwort setzt den Starttag. Weitere Runden öffnen sich nach 14, 28 und 56 Kalendertagen, jeweils nach der vorigen Runde. Jede Runde hat fünf verschiedene Fugen. Auf die vier Aufgaben folgt eine zweite Freeze-Probe. Fehlt bei einer Aufgabe ein gültiger Versuch, wird stattdessen die erste fehlende Aufgabe mit der fünften Fuge nachgeholt. Bei mehreren Ausfällen bleibt die Runde lückenhaft. Nach 20 Ausschnitten ist die Serie beendet. Die Andante-Proben bleiben verfügbar.

**Hörfortschritt** vergleicht gemeinsame Freeze-Treffer mit der Zahl der gültigen Freeze-Versuche pro Runde. Eine einzelne Stimme zählt nur in der entsprechenden Einzelwertung. Ein Strich steht für fehlende Daten. Das ist eine Lernhilfe mit sehr wenigen Beobachtungen. Die Fugen sind unterschiedlich schwer und nicht empirisch kalibriert. Die Messung kann schnelle Aufmerksamkeitswechsel oder Kurzzeitgedächtnis nicht von simultanem Hören unterscheiden. Auch ist die Bekanntheit außerhalb der App nur durch deine Angabe feststellbar.

Die App speichert die Messungen lokal und getrennt vom bisherigen Hörprofil. Surprise wertet auf Wunsch bis zu etwa fünf Sekunden im Arbeitsspeicher aus und speichert keine Tonaufnahme. Drei stabile Tonhöhen sind nötig. Die App akzeptiert je Tonschritt die richtige Richtung und höchstens 1,15 Halbtöne Abweichung. Ohne eindeutige drei Töne wird kein Gesangswert vergeben. Bei Conduct berücksichtigt die App beide zeitlich erfassten Fingerbewegungen mit kleiner Reaktionstoleranz und Gegenbewegungen. Die Fingerwertung hängt auch von der Motorik ab.

### Musik und technische Prüfung

Die 20 kurzen Bearbeitungen stammen aus J. S. Bachs *Wohltemperiertem Klavier*, nach der Bach-Gesellschaft-Ausgabe, Band XIV, Franz Kroll, Breitkopf & Härtel, Leipzig 1866. Die [Scans der historischen Notenausgabe](https://github.com/humdrum-tools/bach-wtc-fugues/tree/master/reference-edition) sind die Vorlage. Die App rendert die Stimmen lokal in ruhigem Übetempo. Verzierungen und Alternativlesarten sind weggelassen. Für unvoreingenommene Messungen stehen die Werkliste und Lösungen nur in den Quelldaten, nicht auf diesem Einstiegsblatt.

Mit `python3 Checks/EncodeTrials.py` lässt sich die getrennte Ressource `Exams.json` aus der manuellen Eingabe neu erstellen. Die Kennung entspricht dem PDF-Dateinamen ohne „wtc“. Die Tests in `ExamTests.swift` prüfen unter anderem die Trennung von der Übebibliothek, Audiowiedergabe aller 60 Linien, die vier Aufgabentypen, Ausschlüsse, die Termine, die gemeinsame Trefferquote sowie simulierte Finger- und Gesangsverläufe. Der Simulatorlauf `BachFlow/testExam` verwendet ein separates Testgerät für die vier Proben, eine gewertete Antwort und den Wiederanlauf.

## Andante · die zweite Hörstunde

Öffne **Bach → Andante → Beginnen**. Plane für den ersten Durchgang etwa zwölf Minuten ein. **16 Schritte** öffnet die Übersicht. Das Listensymbol oben rechts bringt dich auch während der Stunde dorthin. Ein Häkchen bedeutet, dass du einen Schritt bearbeitet hast. Der runde Pfeil zeigt, wo sich ein neuer Versuch lohnt. Über die Übersicht kannst du jeden Abschnitt direkt aufrufen.

| Andante | Drei Stimmen | Conduct |
|---|---|---|
| ![Einstieg](Preview/v52-Horen52.jpg) | ![Drei Antworten auf einmal](Preview/v52-Drei52.jpg) | ![Die beiden Oberstimmen führen](Preview/v52-Dirigieren52.jpg) |

**Deine erste Runde**

1. **Schritte 1–3 · Ankommen.** Hör zuerst die Takte 11–13. Halte auf Wunsch fest, welche Stimmen du zusammen gehört hast. Geh dann an den Anfang des Satzes zurück. Achte auf den Puls unten, die Sprünge oben und die Antwort in der Mitte.
2. **Schritte 4–7 · Zu zweit hören.** Hör jede der drei möglichen Paarungen. Du kannst jede beteiligte Stimme allein vorhören und im Anschluss an die Aufgabe das ganze Trio vergleichen. Beim inneren Mitsingen verstummt nur das hohe G nach dem Einsatz. Die anderen beiden Stimmen spielen unverändert weiter. Das Mikrofon bleibt aus.
3. **Schritte 8–11 · Drei Stimmen führen.** Ordne jedem der drei Verläufe eine Beschreibung zu. Führe dann mit zwei Fingern die Mitte und die Oberstimme. Behalte den Bass im Ohr. Im zweiten Durchgang führen die Hände die Außenstimmen, die Mitte bleibt deine Höraufgabe. In der dritten Runde hörst du in den Takten 36–37 ohne Führung auf den Unterschied im Bass. Erst nach der Antwort siehst du die Auswertung.
4. **Schritte 12–13 · Ohne Hilfe hören.** Einmal Takt 24, einmal Takt 39. Höre jeweils einen Takt und beantworte alle drei Fragen aus dem Gedächtnis. In jedem Versuch gibt es vor der Abgabe nur einen vollständigen Durchgang. Du kannst die Auswahl bis zur Abgabe ändern. Ein Neustart beginnt einen neuen Versuch. Nach der Auflösung hörst du die Stelle bei Bedarf langsam oder mit einer Stimme allein.
5. **Schritte 14–16 · Zurück zum Ganzen.** Vergleiche deinen Höreindruck in derselben Passage mit dem Anfang der Stunde. Höre danach das gesamte Andante. Bei einer Pause merkt sich die App die Stelle auf diesem iPhone. Im letzten Schritt findest du deine Hörantworten, deine Rückmeldungen zum Dirigieren ohne Hilfe und Platz für eine private Notiz.

**Auswertung.** Jede Antwort zählt einzeln. Alle drei Antworten zu einem Takt stammen aus demselben Versuch. Bei Conduct sind die Bewegungen und die Hörfrage zur dritten Stimme getrennt ausgewiesen. Die Anzeige im Hörprofil zeigt die letzten Versuche. Eine gelungene Geste zeigt, wie die Finger den Verlauf abbilden. Sie kann weder das gleichzeitige Hören aller drei Stimmen noch eine nachhaltige Verbesserung belegen. Die Vorher-nachher-Angaben sind freiwillige Selbsteinschätzungen.

Der gespeicherte Stand der F-Dur-Stunde, der Kapitel und der einzelnen Halteübungen bleibt getrennt. Das Andante speichert den aktuellen Schritt, die bearbeiteten Stellen, bis zu 180 Versuche, den Stand der Schlusswiedergabe und die freiwilligen Angaben lokal. Die neue Stunde verwendet den gemeinsamen Orgelklang. Bei der Wiederholung nach einer Aufgabe zeigt die Grafik jede Stimme auf ihrer eigenen Tonhöhenskala. Die drei Linien auf dem Titelbild sind eine Illustration.

## Lange Töne mit Bach

Öffne **Bach → Lange Töne → Das hohe G**. Im Andante aus der Triosonate Nr. 4 e-Moll, BWV 528, wechseln sich die beiden Oberstimmen mit dem Halten ab. Höre die Stelle zunächst im Trio. In Takt 11 trägt die Mittelstimme das D. Wenn oben auf der nächsten Eins das G beginnt, klingt das D noch kurz mit. Achte beim nächsten Hören darauf, was der Bass genau an dieser Stelle macht.

1. Spiel dir das G einzeln vor. Wähle **Nach Gehör halten**. Drücke erst beim Einsatz des G und lass los, sobald die Oberstimme weitergeht. Die anderen beiden Stimmen bleiben hörbar.
2. Beantworte die Frage zum Bass, bevor du den Verlauf ansiehst. Vergleiche **Original** und **Mit Lücke**. Beim zweiten Hören bleibt vom Zielton nur der Anfang übrig. Sing ihn innerlich weiter.
3. Wechsle zu **Das D in der Mitte**. Jetzt hörst du dieselbe Stelle aus der anderen Stimme. Spiele danach **Conduct** mit zwei Fingern. Führe links die Mitte und rechts die Oberstimme. Bleib beim langen Ton mit einem Finger ruhig und bewege den anderen mit der schnellen Figur. Höre dabei weiter auf den Bass.
4. Versuche die verwandte Stelle in Takt 36–37. Wähle dann **Andante hören** und lass das iPhone liegen. Findest du den Wechsel auch im ganzen Satz wieder?

| Hörstelle | Frage nach dem Bass | Rückmeldung |
|---|---|---|
| ![Das hohe G](Preview/v51-Andante.jpg) | ![Bassfrage](Preview/v51-Bassfrage.jpg) | ![Zeitvergleich und Lücke](Preview/v51-Haltedauer.jpg) |

Die drei weiteren Aufgaben verwenden die Sinfonien Nr. 1 (BWV 787, E oben), Nr. 5 (BWV 791, Des in der Mitte) und Nr. 11 (BWV 797, fünf Takte A im Bass). Die App vergleicht den Fingerdruck mit der Tondauer. Anfang und Ende dürfen je 0,55 Sekunden abweichen, mindestens 68 Prozent des Tons müssen abgedeckt sein. Das Hörprofil zeigt für die letzten zehn Versuche getrennt, wie oft Tondauer, Hörfrage oder beides gelangen. Bis zu 160 Ergebnisse bleiben auf dem Gerät. Die App verwendet hier kein Mikrofon.

Der zweite Satz steht in h-Moll. Du findest alle 45 Takte unter **Bach → Alle Kapitel → 10** und **Explore → Organ**. Das gewählte Übetempo von 48 Vierteln pro Minute ergibt 3 Minuten und 45 Sekunden. Die App erzeugt den Orgelklang auf dem Gerät. Triller und Vorschläge sind auf ihre Haupttöne vereinfacht.

## Einstieg in die F-Dur-Invention

Öffne **Bach → Invention in F-Dur**. Die erste Hörstunde führt dich in 14 Schritten durch Johann Sebastian Bachs Invention Nr. 8 in F-Dur, BWV 779. Plane etwa zehn Minuten ein, mit Wiederholungen auch länger. **14 Schritte** führt zu jeder einzelnen Aufgabe. Tippe die Invention erneut an, um nach einer Pause weiterzumachen.

| Einstieg | Mitsingen | Blind hören |
|---|---|---|
| ![Bach hören](Preview/v5-Start.jpg) | ![Mitsingen mit einer Lücke](Preview/v5-Singen.jpg) | ![Zwei Finger ohne Vorgabe](Preview/v5-Blind.jpg) |

## Die erste Hörstunde

1. **Das ganze Stück hören.** Leg das iPhone vor dich und lass die Hände ruhen. Geh ein paar Takte mit der Stimme, die dich zuerst interessiert. Was hörst du währenddessen von der anderen?
2. **Nachsingen und antworten.** Hör die Sprünge oben, dann beide Stimmen. Übernimmt der Bass die Sprünge, läuft die obere Stimme weiter. Bei **Mit Lücke** singst du genau diesen Lauf selbst, über dem hörbaren Bass. Inneres Mitsingen genügt. Die Hörstunde benutzt kein Mikrofon.
3. **Einer Linie folgen und die andere wahrnehmen.** Bleib mit einem Finger bei der Oberstimme. Tippe anschließend bei jedem Beginn der Figur auf die Stimme, die sie gerade übernimmt. Nimm schon den allerersten Einsatz mit.
4. **Zwei Hände führen.** In Takt 2 beginnt die Antwort unten. Auf der Eins von Takt 3 spielen beide Stimmen dasselbe F. Es ist der Zielton der einen und der Höhepunkt der anderen. Zeige ihre Entfernung mit zwei Fingern. Nach dem gemeinsamen Ton öffnet sich der Abstand wieder.
5. **Ohne Bild und an einer anderen Stelle hören.** Wenn die Kreise verschwunden sind, höre nach den Richtungen. In Takt 12 wechseln die Rollen. In den Takten 17–18 führst du beide Stimmen ohne Vorführung und beantwortest eine Frage, bevor du den Verlauf siehst.
6. **Das Werk wieder als Ganzes hören.** Lege das iPhone weg. Erkennst du den Moment des Zusammentreffens, bevor er da ist? Unter **Was hörst du jetzt?** kannst du dir eine persönliche Beobachtung notieren. Sie liegt nur auf dem Gerät.

## Conduct und Follow

Bei **Follow** führst du eine Stimme mit einem Finger. Bei **Conduct** halte links einen Finger für die tiefere und rechts einen für die höhere Stimme auf dem Bildschirm. Nach kurzem Halten beginnt die Musik. Bewege jeden Finger nach oben oder unten, wenn die zugehörige Stimme steigt oder fällt. Zeige die großen Bögen. Bei einer Pause kannst du den Finger ruhen lassen. Bleib bis zum Schluss in Kontakt.

| Stufe | Aufgabe |
|---|---|
| 1 · Vormachen | Sieh zu, wie die Stimmen auf einer gemeinsamen Tonhöhenskala verlaufen. |
| 2 · Mitführen | Begleite die farbigen Kreise mit den Fingern. |
| 3 · Loslassen | Die Vorgabe verblasst im ersten Teil. Führe die Linien nach Gehör weiter. |
| 4 · Blind hören | Du siehst nur deine eigenen Bewegungen. Die Stimmen spielen ohne Hervorhebung in der Mitte. |
| 5 · Übertragen | Wende das Gehörte an einer anderen Stelle an. Ein erneuter Versuch kann dieselbe Passage verwenden. |

Die Linien der Auswertung zeigen die Partitur, die Punkte die Finger. Kurze Abschnitte werden nach Richtung und Ruhe verglichen. Beide Finger bekommen denselben zeitlichen Spielraum von bis zu 360 Millisekunden. Conduct beachtet auch längere gehaltene Töne, Gegenbewegung und die gemeinsame Höhe beim ersten geeigneten Einklang. Das helle Band markiert eine Stelle zum Nachhören. Mit **Takt … langsam hören** spielst du einen kurzen Abschnitt mit höchstens 65 Prozent des Tempos. **Hervorheben** macht eine einzelne Stimme deutlicher. Der erneute Versuch kann bis auf 55 Prozent verlangsamt werden.

| Stimmen und Hände | Akademie | Hörprofil |
|---|---|---|
| ![Beispiel mit simulierter Geste](Preview/v5-Auswertung.jpg) | ![Acht Begriffe](Preview/v5-Akademie.jpg) | ![Unabhängige Versuche](Preview/v5-Profil.jpg) |

Die Aufnahmen zeigen den iPhone-Simulator. Die Beispielgeste prüft die Bedienung und ist absichtlich keine musikalische Musterlösung.

### Heute, Akademie und Hörprofil

- **Heute** stellt fünf Aufgaben zusammen. Zuerst kommen offene Schwierigkeiten, dann fällige Wiederholungen und neue Stellen. Der nächste Versuch kann mehr oder weniger Führung enthalten. Nach selbständigen Erfolgen an verschiedenen Tagen wachsen die geplanten Abstände auf 1, 3, 7 und 14 Tage. Falls zu wenig neue Aufgaben übrig sind, kann die Runde bereits geübte Stellen vorziehen.
- **Akademie** verknüpft Imitation, Gegenbewegung, Vorhalt, Stimmtausch, Engführung, Umkehrung, Orgelpunkt und Kontrasubjekt mit konkreten Hörfragen und passenden Übungen. Bei Stimmtausch und Umkehrung gibt es zwei Beispiele zum Vergleichen.
- **Hörprofil** zeigt je Bereich die gelungenen Versuche unter den letzten zehn ohne eingeblendete Führung. Ein Strich bedeutet, dass dafür noch keine Beobachtung vorliegt. Die Finger zeigen, wie du die Bewegung nachzeichnest. Daraus allein lässt sich kein Hörvermögen ableiten. Die App hat keinen Nachweis dafür, ob eine Passage für dich unbekannt ist.
- **Klang** bietet Flügel, Cembalo, Orgel, Streicher, Vokalensemble und getrennte Register. Alle Klänge werden aus den Noten auf dem Gerät synthetisiert. Bei einer blinden Geste ersetzt der Flügel die getrennten Register. **Explore** bietet dieselben sechs Klänge.

### Fortschritt und freie Auswahl

Ein Kapitel gilt als gelöst, sobald du an jeder zugehörigen Hörstelle die Frage richtig beantwortet, alle Themeneinsätze richtig zugeordnet und beide Bewegungsaufgaben ohne Führung bestanden hast und das Stück ganz durchgelaufen ist. Ein Fehlversuch lässt sich wiederholen oder überspringen. Versuche mit Führung und Transferaufgaben bleiben getrennt. Das Beenden der Hörstunde vergibt keinen pauschalen Kapitelabschluss.

Die App übernimmt beim Update die bisherige Position im Lehrgang und zählt frühere Abschlüsse aus Version 4 als besucht. Die alte Speicherung bleibt erhalten. Die letzten 500 Einträge des Hörverlaufs, Übungsabstände, Klangwahl und die freiwillige Notiz bleiben lokal. Einzelne Fingerdaten und Tipps werden nur für die aktuelle Übung im Arbeitsspeicher gehalten.

Unter **Alle Kapitel** kannst du aus einer Hörstelle direkt **Follow**, **Conduct**, **Follow the Theme** oder über das Menü **Ganzes Stück** wählen. Über die Taktauswahl bei Follow und Conduct lässt sich auch das ganze Stück begleiten. Für eine andere Paarung wähle zunächst die bisherigen Stimmen ab. Andere hörbare Stimmen spielen immer mit. Eine eigene Auswahl von Stimmen oder Takten bleibt freies Üben und zählt nicht zum Kapitelabschluss. Für das ganze Werk im Konzertmodus gilt das reguläre Tempo.

Der Lehrgang läuft offline ab iOS 17 im Hochformat. **Train**, **Explore** und **Sing** sind auf Englisch verfügbar.

### Die zehn Kapitel

| Kapitel | Stück | Worauf du hörst |
|---|---|---|
| 1 | Invention Nr. 4 d-Moll · BWV 775 | Die schnellen Töne wechseln zwischen den Stimmen. |
| 2 | Invention Nr. 8 F-Dur · BWV 779 | Drei Hörstellen zu Nachahmung, gemeinsamem Ton und Rollentausch. |
| 3 | Aus meines Herzens Grunde · BWV 269 | Sopran und Alt gehen aufeinander zu. |
| 4 | Sinfonia Nr. 1 C-Dur · BWV 787 | Über der bewegten Mitte bleibt ein Ton liegen. |
| 5 | Sinfonia Nr. 12 A-Dur · BWV 798 | Der Bass trägt den Puls und übernimmt die Figur. |
| 6 | Fuge e-Moll · BWV 855 | Die Oberstimme lässt Platz für die zweite Stimme. |
| 7 | Fuge c-Moll · BWV 847 | Der ersten Stimme unter der Antwort folgen. |
| 8 | Fuge C-Dur · BWV 846 | Zwei Hörstellen zu Gegenbewegung und Engführung. |
| 9 | Contrapunctus I · BWV 1080 | Vier Einsätze und das Zusammenspiel der Stimmen. |
| 10 | Triosonate Nr. 4 e-Moll · BWV 528, II. Andante | Ein Ton bleibt liegen, während die beiden anderen Stimmen weitergehen. |

Die drei Fugen in den Kapiteln 6 bis 8 stammen aus dem ersten Band des Wohltemperierten Klaviers. Die c-Moll-Fuge ist in dieser Version eigens im Lehrgang verfügbar. **Explore** umfasst jetzt 38 Werke. Vier Aufgaben zum Andante ergänzen die 1.620 bisherigen Aufgaben in **Train**.


## Weitere Übungsbereiche

| Training | Conduct | Bibliothek | Stimmenmischer |
|---|---|---|---|
| ![Train](Preview/v3-train.jpg) | ![Mit beiden Händen dirigieren](Preview/v3-conduct.jpg) | ![Explore](Preview/v2-library.jpg) | ![Zwei Takte mit hervorgehobenem Alt](Preview/v2-loop.jpg) |

## Train · Hear together

Die sechs Übungen stehen direkt unter der Tagesrunde. Jede neue Phrase entsteht auf dem Gerät. Die Übungen sind eigenständig und lassen eine angefangene Tagesrunde unverändert. **New phrase** lädt eine neue Aufgabe. Wiederholungen derselben Phrase sind zum Üben da und ändern den Punktestand nicht.

### Conduct

1. Öffne **Train → Conduct** und lege das iPhone flach vor dich. **Watch demo** führt eine eigene Beispielfolge vor. Die Farben stimmen mit den beiden Fingerfeldern überein.
2. Lege links einen Finger auf den türkisfarbenen Kreis für die tiefe Stimme und rechts einen auf den goldenen für die hohe Stimme. Halte beide kurz still, bis die Musik beginnt.
3. Der erste Ton gibt dir die Ausgangslage. Bewege jeden Finger nach oben, wenn seine Stimme steigt, und nach unten, wenn sie fällt. Eine Bewegung um ungefähr eine Hilfslinie reicht. Lass die Finger bei gehaltenen Tönen ruhig und bleib bis zum Schluss in Kontakt mit dem Bildschirm.
4. Bei der Auswertung zeigt die durchgezogene Linie die Melodie. Die gepunktete Linie zeigt die gemessene Bewegung. Die App wertet pro Hand die Richtung zwischen zwei Schlägen aus. Kleine Bewegungen unter 3,6 Prozent der Feldhöhe gelten als Stillhalten. Als Position zählt der mittlere der drei nach 72, 81 und 90 Prozent des Schlags erfassten Höhenwerte. Rote Ringe markieren Abweichungen. **First miss** nennt den ersten abweichenden Schlag.
5. Höre die Melodien mit **Upper**, **Lower** oder **All voices** noch einmal an. Mit **Practise this phrase again** kannst du dieselbe Folge wiederholen. Über das Menü **5 beats** kannst du zu sieben Schlägen mit gehaltenen Tönen wechseln. Dort lässt sich auch die räumliche Trennung abschalten.

Die Treffer hängen vom Hören, der Handkoordination und der Audioverzögerung ab. Der Wert beschreibt, wie gut die Fingerbewegungen der Musik folgten. Er misst die Aufmerksamkeitsverteilung im Kopf nicht direkt. Bei merklicher Verzögerung probiere kabelgebundene Kopfhörer oder den Lautsprecher.

| Demo | Zwei Kontakte | Auswertung | Zeichnen |
|---|---|---|---|
| ![Vorgeführte Bewegung](Preview/v3-demo.jpg) | ![Zwei Finger beim Dirigieren](Preview/v3-playing.jpg) | ![Beispiel mit simulierten Gesten](Preview/v3-conduct-result.jpg) | ![Zwei gezeichnete Kurven](Preview/v3-draw.jpg) |

Die Screenshots zeigen Testgesten aus dem Simulator. Bei Conduct hat der Test zwei Finger gedreht, ohne der Melodie zu folgen. Entsprechend weichen die Bewegungen von den Zielstimmen ab.

### Die fünf weiteren Übungen

Wähle zwei oder drei Stimmen und eine kurze oder längere Variante. **Split sound** verteilt verschiedene Klangfarben auf die Stereokanäle. Die Oberstimme liegt rechts, die Unterstimme links. Ohne diese Hilfe hörst du alle Stimmen im gleichen Klang aus der Mitte.

| Übung | Aufgabe |
|---|---|
| Parallel Motion | Jede Stimme kommt zu ihrem Anfangston zurück. Wähle für jede Stimme den Weg dazwischen. Mehrere Stimmen dürfen denselben Verlauf haben. |
| Draw the Voices | Zeichne jede gehörte Melodie nach dem Hören von links nach rechts. Die senkrechten Linien markieren die Töne. Beginne beim ersten und ende beim letzten Punkt. Zeichne erneut, um eine Zeile zu korrigieren. |
| Freeze | Die Wiedergabe endet an einer zufälligen Stelle. Gib für jede Stimme an, ob der letzte Ton höher, gleich hoch oder tiefer als der vorletzte war. |
| Double Error | Vergleiche zwei Durchgänge. Zwei verschiedene Stimmen ändern je einen Ton. Der erste Ton bleibt gleich. Markiere je eine Position in den betroffenen Zeilen. |
| Inner Hearing | Beim zweiten Hören fallen zwei Stimmen für einige Schläge aus. Stelle dir die Fortsetzung vor. Vergleiche die ersten Töne nach der Lücke mit den entsprechenden Tönen im Original. |

| Parallel Motion | Freeze | Double Error | Inner Hearing |
|---|---|---|---|
| ![Linien erkennen](Preview/v3-parallel.jpg) | ![Den letzten Schritt erkennen](Preview/v3-freeze.jpg) | ![Fehlerpositionen](Preview/v3-double.jpg) | ![Rückkehr der Stimmen](Preview/v3-inner.jpg) |

**Check all voices** wertet die Antworten gemeinsam aus. Im Hörprofil unter **Hear together** zählt ein Versuch als Treffer, wenn alle gefragten Stimmen beim ersten Durchlauf korrekt sind. Bei Conduct siehst du zusätzlich die richtigen Einzelbewegungen pro Hand. Der obere Tageszähler im Profil gilt für die bisherigen Hörübungen. Die App speichert die Ergebnisse und Übungseinstellungen lokal. Fingerpositionen und Zeichnungen werden nicht dauerhaft gespeichert. Alle sechs Übungen funktionieren ohne Mikrofon.

## Train · Tagesrunde und Listening skills

**Start training** beginnt eine Tagesrunde mit zehn Aufgaben. Plane ungefähr fünf Minuten ein. Für gezieltes Training wählst du unter **Listening skills** eine Übungsart mit fünf Aufgaben. Bei **Resume session** setzt du die letzte offene Runde fort. Eine neue Runde ersetzt die offene Runde. Bereits gewertete Antworten bleiben im Hörprofil.

Höre den Ausschnitt bis zum Ende. Bei einem Melodievergleich hörst du danach beide Varianten A und B an. Du kannst alles beliebig oft wiederholen. Sobald du antwortest, zeigt die App die Linien, erklärt die Lösung und lässt dich die Stimmen einzeln und zusammen nachhören. Nur die erste Antwort zählt.

| Übung | Aufgabe |
|---|---|
| Count the voices | Unterscheide zwei, drei oder vier Stimmen. |
| Follow one voice | Merke dir den Anfangston, verfolge diese Stimme im Satz und erkenne ihre Melodie wieder. |
| Find the change | Finde heraus, in welcher Stimme sich beim zweiten Hören ein Ton verändert. |
| Switch focus | Wechsle beim Hinweis die Stimme. Bestimme für beide Abschnitte die Richtung des jeweils letzten Tonschritts. |
| The missing voice | Führe eine kurz ausgeblendete Stimme innerlich weiter. Kehrt sie auf demselben Ton wie im ersten Durchlauf zurück? |
| Musical memory | Höre zuerst den gesamten Ausschnitt. Erst danach erfährst du, welche Stimme du wiedererkennen sollst. |
| Two at once | Vergleiche bei zwei Stimmen gleichzeitig, ob sie höher oder tiefer enden, als sie begonnen haben. |
| Find the subject | Höre ein Fugenthema und finde die Stimme, in der es zu Beginn des Ausschnitts einsetzt. |

Das Diagramm oben rechts öffnet dein [Hörprofil](Preview/v2-profile.jpg) unter **Listening profile** mit den Ergebnissen pro Übungsart. Für Aufgaben mit einer Zielstimme siehst du zusätzlich, wie oft du bei Ober-, Mittel- und Unterstimmen richtig lagst. Diese Werte umfassen verschiedene Schwierigkeitsstufen.

Jede Übungsart hat fünf Stufen. Drei richtige Antworten in vier Versuchen erhöhen die Stufe, zwei Fehler in drei Versuchen bringen wieder mehr Hilfe. Die Stimmen unterscheiden sich anfangs in Klangfarbe und Position im Stereobild. Auf Stufe fünf hörst du sie mit derselben Orgelklangfarbe aus der Mitte. Nach der ersten Tagesrunde gewichtet die App schwierigere und länger zurückliegende Übungen bei der Auswahl der zwei zusätzlichen Aufgaben stärker.

## Explore

Du kannst 11 Inventionen, 15 Sinfonien, 9 Fugen, 2 Choräle und den langsamen Satz einer Orgelsonate nach Gattung filtern und mit dem Herz unter **Saved** ablegen. Das zuletzt geöffnete Stück steht in seiner Liste oben.

Öffne zum Ausprobieren *Contrapunctus I* und scrolle zu **Theme entries**. Wähle einen Einsatz nach den ersten Takten. Die App springt dorthin, hebt die Stimme hervor und startet die Musik. Wähle **2 bars** und versuche nach **Reset mix**, die Linie weiterzuhören.

- **Solo** spielt eine Stimme allein. **Focus** rückt sie nach vorn. **Mute** blendet sie aus. **Reset mix** stellt alle Stimmen wieder her.
- Ziehe den Regler oder springe mit den Pfeilen taktweise. Über das Temposymbol wählst du zwischen 50 und 125 Prozent. **Loop** wiederholt einen, zwei oder vier Takte ab dem aktuellen Takt, höchstens bis zum Stückende.
- **Mixed stops** gibt den Stimmen unterschiedliche Klangfarben. **Organ** verwendet einen gemeinsamen Orgelklang. Daneben stehen **Grand piano**, **Harpsichord**, **Strings** und **Vocal ensemble** zur Verfügung. Bei Stücken mit markierten Themeneinsätzen erscheint **Theme entries** unter den Loop-Einstellungen.

## Sing

In Bachs *Aus meines Herzens Grunde* (BWV 269) kannst du Sopran, Alt, Tenor oder Bass üben.

| Stimmwahl | Mitlaufende Partitur | Beispielauswertung | Einzelner Takt |
|---|---|---|---|
| ![Wahl der Stimme](Preview/v2-sing.jpg) | ![Alle vier Stimmen](Preview/playing.jpg) | ![Künstliches Feedback](Preview/feedback.jpg) | ![Wiederholung](Preview/retry.jpg) |

1. Tippe auf die Wiedergabetaste neben Sopran, Alt, Tenor oder Bass. Die App spielt den Anfang an und wählt die Stimme aus. Das angezeigte Intervall ist der Tonumfang dieser Stimme im Choral.
2. Wähle **Start practice**. Höre die erste Phrase mit **All voices** und danach die eigene Stimme mit **Alto only** oder dem entsprechenden Stimmnamen.
3. Setze Kopfhörer auf und wähle **Sing my part**. Erlaube den Mikrofonzugriff, wenn du Rückmeldung möchtest. Höre den Anfangston und zwei Schläge. Singe oder summe anschließend, während die Orgel die drei anderen Stimmen spielt. Du kannst auch in einer anderen Oktave singen.
4. Die ausgefüllten Töne in deiner Linie wurden erkannt. Hohle Töne zeigen Abweichungen oder zu wenig Signal. **Practise bar** öffnet den vorgeschlagenen Takt. Mit **Full phrase** kommst du zurück. Bei zu wenig Signal gibt es keine Wertung.
5. Über die Pfeile wechselst du zwischen fünf Phrasen. Tippe auf den Titel der Phrase, um einen einzelnen Takt zu üben, die bisherige Bestwertung zu sehen oder den ganzen Choral zu hören. Der erste Takt schließt den Auftakt ein.

**Practise without a microphone** lässt deine Stimme ebenfalls aus, verwendet kein Mikrofon und fragt nach deinem eigenen Eindruck. Unter der Tempoanzeige öffnet **Try sample feedback** ein markiertes Beispiel mit künstlichen Fehlern. Das Beispiel zählt nicht für die Bestwertung.

## Ton und Datenschutz

Train und Explore benötigen kein Mikrofon. Hörprofil, angefangene Runde, Favoriten und die letzte Stückauswahl bleiben lokal auf dem Gerät. Nur für die Gesangsauswertung unter **Sing my part** benötigt die App Zugriff auf das Mikrofon.

In Sing erzeugt die App einen weichen Orgelklang in Stereo. Die farbigen Linien zeigen Tonhöhe und Dauer auf zwei Systemen. Die Notenpositionen folgen der Schreibweise der Partitur. Das Metronom oben rechts stellt das Tempo von 48 bis 100 Schlägen pro Minute ein.

Die Stimmerkennung wertet den mittleren Abschnitt eines Tons aus. Als Treffer gilt eine Abweichung bis 60 Cent in einer beliebigen Oktave. Bei mehr als 60 Prozent unhörbaren Tönen verwirft die App den Versuch. Eine andere Stimme nennt sie nur bei mehreren eindeutigen Übereinstimmungen. Das ist ein Übungshinweis. Geräusche, starkes Vibrato, Bluetooth-Verzögerungen und Musik aus dem Lautsprecher können die Auswertung beeinflussen.

Die App hält das aktuelle Audiosignal nur kurz im Arbeitsspeicher. Sie speichert und überträgt keine Aufnahmen. Stimmwahl, zuletzt geöffnete Phrase, Tempo, manuelle Zeitkorrektur und Bestwerte pro Stimme und Phrase liegen lokal in UserDefaults. Es gibt keine Konten, Käufe oder Analyse-Dienste. Die Web-App führt ihre eigene Lernhistorie.

## Aus Xcode starten

Öffne [HearEveryVoice.xcodeproj](HearEveryVoice.xcodeproj) in Xcode. Wähle das Schema **HearEveryVoice** und einen iPhone-Simulator oder ein entsperrtes, gekoppeltes iPhone. Für einen eigenen Geräte-Build wählst du im Target unter **Signing & Capabilities** dein Apple-Entwicklungsteam. Mit **⌘R** startest du die App, mit **⌘U** die Tests. Die App benötigt keine Paketinstallation. Für ein Update der vorhandenen Entwicklungs-App das gleiche Team und die Bundle-ID `de.fliegenbart.heareveryvoice.prototype` beibehalten und die App über die vorhandene Version installieren.

Getestete Build-Umgebung ist Xcode mit dem iOS-26.4-SDK. Das Projekt enthält Quellcode, Ressourcen und Tests. Zertifikate, Geräteschlüssel und Profile bleiben außerhalb des Projekts. Eine lokal signierte Entwicklungsversion muss bei Ablauf ihres Profils neu signiert werden.

## Reproduzierbare Audioprüfung

Für die sechs Klangfarben der Hörstunde nutze `bash Checks/CheckTimbres.sh`. Das Skript rendert die ersten drei Takte von BWV 779 bei 80 Prozent des regulären Tempos mit demselben Klangerzeuger wie auf dem iPhone. Es prüft die Pegel beider Stimmen zusammen und legt sechs Mono-Dateien mit 44,1 kHz im temporären Verzeichnis ab. Die Reihenfolge ist Flügel, Cembalo, Orgel, Streicher, Vokalensemble und getrennte Register.

### Gesangsauswertung

Aus diesem Ordner auf einem Mac mit Xcode ausführen.

```sh
BUILD_DIR="$(mktemp -d)"
swiftc -O HearEveryVoice/Chorale.swift HearEveryVoice/Sound.swift Checks/AudioChecks.swift -o "$BUILD_DIR/AudioChecks"
"$BUILD_DIR/AudioChecks" "$PWD/HearEveryVoice/Resources"
```

Der Test speist für jede der 20 Kombinationen aus Stimme und Phrase zwei Signale ein. Er verwendet die gerenderte Einzelstimme bei 44,1 kHz und einen synthetischen Ton mit Obertönen und Vibrato bei 48 kHz. Die 40 Durchläufe umfassen 450 gewertete Noten einschließlich an Abschnittsgrenzen geteilter Töne. Das prüft den digitalen Signalweg ohne Mikrofon, Raumakustik oder Funkübertragung.

## Prüfungen für Version 5.2

Alle 36 XCTest-Tests haben auf dem iPhone-17-Pro-Max-Simulator bestanden. Der zusätzliche Bedienungstest **BachFlow.testTrio** auf dem iPhone-17e-Simulator prüfte den Höreindruck nach der ersten Wiedergabe, die gemeinsame Abgabe der drei Antworten, die Wiedergabe der Mittelstimme, den Wiedereinstieg in Conduct, den Wechsel zur Lücke im hohen G und die Rückkehr zur Invention. Die gezeigten Bildschirmaufnahmen stammen aus dem Simulator. Im separaten Modelltest gelangen alle 16 Schritte der Andante-Stunde, alle 14 Schritte der Invention und die sechs Halteübungen. Der Lehrgang schloss mit simulierten richtigen Antworten 62 von 62 Schritten ab. Bei falschen Antworten, falschen Zuordnungen und unbewegten Fingern erhielt kein Kapitel den Status gelöst. Version 5.2.0 (Build 9) wurde als Entwicklungs-App auf dem gekoppelten iPhone 17 Pro Max installiert. Xcode bestätigte den Start und den laufenden Prozess bei der Nachprüfung. Die musikalische Bedienung mit echten Fingern auf diesem Gerät und die Lernwirkung sind dadurch noch nicht geprüft.

Mit `bash Checks/CheckTrioAudio.sh` kannst du die Klangprüfung für 70 Varianten reproduzieren. Jede erwartete Stimme muss ein Signal liefern, ausgelassene Stimmen müssen still bleiben. Die Summe muss endlich und unter Vollaussteuerung bleiben. Die höchste gemessene absolute Amplitude lag bei 0,611 oder niedriger. Die Hörprobe im temporären Verzeichnis enthält die beiden Stellen ab Takt 12 und ab der Mitte von Takt 36. Sie zeigt erst das Trio, dann den Bass allein und am Schluss wieder das Trio. Die Prüfung umfasst die digitale Klangerzeugung vor der Ausgabe auf einem Lautsprecher oder Kopfhörer.

Mit `bash Checks/CheckCourse.sh --trio` kannst du die 16 Schritte mit simulierten Audiostopps und Fingerdaten durchspielen. Der Test prüft auch den Neustart nach einer Unterbrechung, den Vergleich der beiden Höreindrücke, eine einzelne falsche Stimme und eine richtige Hörantwort bei gleichzeitig unbewegten Fingern. Die vier zusätzlichen XCTest-Tests in [TrioTests.swift](HearEveryVoiceTests/TrioTests.swift) prüfen unter anderem Notendaten, Stimmgruppen, die Lücke im G, die beiden Transfertakte und die getrennte Speicherung.

## Frühere Prüfungen für Version 5.1

Im iPhone-17-Pro-Max-Simulator bestanden alle 32 XCTest-Tests für Version 5.1.0 (Build 8). Die Tests prüfen unter anderem alle 1.624 Aufgaben, die Töne der drei Stimmen und für jede Hörstelle, dass bei „Mit Lücke“ nur die Dauer des Zieltons geändert wird. Die Installation von Build 8 auf dem gekoppelten iPhone 17 Pro Max wurde über die Versionsabfrage am Gerät bestätigt.

Der Bedienungstest **BachFlow.testAndante** im iPhone-17-Pro-Max-Simulator prüft die Haltefläche, die anschließende Hörfrage, die Auswertung, das Hören mit Lücke, den Wechsel der Stelle, Conduct, den Konzertmodus und die Auswahl unter Explore.

### Frühere Prüfungen für Version 5.0

Im iPhone-17-Pro-Max-Simulator bestanden alle 30 XCTest-Tests und die drei Bedienungstests der Gruppe **BachFlow**. Die Tests umfassen die sechs Klänge samt Blockübergängen, großzügige Fingerbögen bei den gemeinsamen Tönen F und G, gleichlaufende und stillstehende Finger, einen gehaltenen Basston, Wiederholungsabstände und den Übergang von Version 4. Die Bedienungstests prüfen unter anderem die Akademie, beide Finger, die Transferfrage, den Wechsel zur Themenaufgabe und die Rückkehr aus dem ganzen Stück.

### Lehrgang und Halteübungen in 5.1

Der separate Modelltest arbeitet mit den eingebauten Partituren und simuliert das Ende der Wiedergabe. Ausführen im Projektordner mit Xcode auf dem Mac.

```sh
bash Checks/CheckCourse.sh
bash Checks/CheckCourse.sh --negative
bash Checks/CheckCourse.sh --lesson
bash Checks/CheckCourse.sh --holds
```

- Der positive Durchlauf erledigt 62 von 62 Schritten und löst alle zehn Kapitel. Er liest den gespeicherten Stand erneut ein.
- Bei 13 falschen Hörantworten, 26 unbewegten Gesten und 34 falschen Stimmzuordnungen bleiben alle 52 Übungen offen. Die zehn vollständigen Wiedergaben werden separat gezählt. Kein Kapitel ist gelöst.
- Die Hörstunde durchläuft alle 14 Schritte, die acht Akademiefragen, die Navigation der Tagesrunde und das erneute Laden der Notiz.
- Für jede der sechs Halteübungen prüft das Skript einen gelungenen Versuch, eine falsche Tondauer und eine falsche Antwort sowie Unterbrechungen und das Laden der gespeicherten Ergebnisse.

Die eigenständige Prüfung der Notendatei von BWV 847 in [Encode847.py](Checks/Encode847.py) umfasst alle 31 Takte und Haltebögen.

### Frühere Prüfungen für Version 3

Version 3.0.0 (Build 3) wurde zuvor auf dem iPhone 17 Pro Max installiert und gestartet.

Im iPhone-17-Simulator mit iOS 26.4 bestanden 19 XCTest-Tests. Die Tests erzeugen 2.160 Übungsvarianten für die neuen Aufgaben, prüfen die Bewegungsrichtungen und vergleichen die gehörten Stimmen mit den richtigen Antworten. Zwei Tests spielen die Übungsabläufe mit laufender Tonwiedergabe durch. Drei zusätzliche UI-Tests bestanden. Sie prüften zwei gleichzeitige Kontakte, die Auswertung in Conduct, das Zeichnen auf zwei Flächen und die vollständige Bedienung der anderen vier Übungen mit jeweils drei Stimmen.

Die Tests decken auch die bisherigen Funktionen ab. Dazu gehören die Prüfung der 37 Partituren und 1.620 Höraufgaben, der Stufenwechsel, das Fortsetzen einer Runde, die Übernahme der bisherigen Sing-Einstellungen in Testdaten, die Stimmenmischung, die Wiederholung von Takten und die Tonhöhenerkennung. Die Bildschirmfotos stammen aus dem Simulator. Die Aufnahmen von Partitur und Beispielauswertung zeigen die bereits in Version 1 vorhandene Sing-Übung.

### Optionale UI-Prüfung

Die Dateien in [Checks/Simulator](Checks/Simulator) erzeugen in einer temporären Kopie ein zusätzliches Xcode-Schema. Die UI-Tests benötigen Xcode, Ruby mit dem Gem `xcodeproj` und einen installierten Simulator. Im Projektordner kannst du sie so ausführen.

```sh
CHECK_DIR="$(mktemp -d)"
cp -R HearEveryVoice HearEveryVoiceTests HearEveryVoice.xcodeproj "$CHECK_DIR/"
cp Checks/Simulator/Inspect.swift Checks/Simulator/probe.rb "$CHECK_DIR/"
(
  cd "$CHECK_DIR" || exit 1
  ruby probe.rb && xcodebuild -project HearEveryVoice.xcodeproj -scheme Probe -destination 'platform=iOS Simulator,name=iPhone 17' -parallel-testing-enabled NO test
)
```

Der Gestentest verwendet eine Zwei-Finger-Geste, ohne Kenntnis der Melodie. Er prüft, ob die App Kontakte erkennt und zur Auswertung gelangt. Für die musikalisch korrekte Bewegung gibt es einen getrennten Test mit berechneten Fingerverläufen.

### Aufgaben neu erzeugen

Die Aufgabenbank liegt fertig in der App. Mit `python3 Checks/Encode528.py` kannst du die drei Stimmen des Andante aus der mitgelieferten Transkription in `Library.json` neu schreiben. Das Skript kontrolliert Taktlängen und Haltebögen. Mit `python3 Checks/MakeLessons.py` kannst du sie aus den mitgelieferten Notendaten erneut erzeugen. Das Skript überschreibt `HearEveryVoice/Resources/Questions.json`. Zum Bauen und Benutzen der App ist Python nicht erforderlich.

Die tatsächliche Lernwirkung, der Test mit zwei echten Fingern auf dem iPhone, die Gesangsauswertung mit einer realen Stimme und die Verzögerung von Bluetooth-Kopfhörern sind mit diesen Tests nicht geprüft.

## Herkunft

- Die [Transkription des Andante](Checks/Encode528.py) verwendet den [Druck der Bach-Gesellschaft, Band XV, herausgegeben von Wilhelm Rust, Leipzig 1867, S. 43–46](https://s9.imslp.org/files/imglnks/usimg/9/97/IMSLP01313-BWV0528.pdf#page=4). Die drei Stimmen umfassen zusammen 1.355 Töne. Haltebögen sind als durchklingende Töne erfasst. Verzierungen sind vereinfacht, Fermaten nicht verlängert. Eine unabhängige musikalische Korrektur der Übertragung steht aus.

- Für BWV 847 wurde die Fuge aus dem [Druck der Bach-Gesellschaft, Band XIV, Franz Kroll, Leipzig 1866, S. 8–9, IMSLP Nr. 02207](https://imslp.org/wiki/Prelude_and_Fugue_in_C_minor,_BWV_847_(Bach,_Johann_Sebastian)) in drei Stimmen übertragen. Die Schlussakkorde sind den drei Spuren zugeordnet. Die Übertragung wurde technisch und anhand ausgewählter Stellen geprüft. Eine unabhängige musikalische Korrektur jedes Tons steht aus. Die acht anderen Stücke des Lehrgangs kommen aus der vorhandenen Sammlung.

- Die sechs Übungen in **Hear together** verwenden kurze, eigens für die Aufgaben erzeugte Tonfolgen. Die Tonhöhen, Richtungswechsel, Lücken und Vergleichsvarianten entstehen lokal. Die bisherigen Hörübungen und Explore nutzen die Bach-Partituren.

- Die [Web-App](https://github.com/Fliegenbart/heareveryvoice/tree/49a1d6f7cc11f2d510c28f02ff77007898a864a5) liefert die Notendaten sowie die Module music.js und pitch.js. Practice.js übernimmt den Ausschnitt und die Zuordnung anderer Stimmen für die iPhone-App.
- Die [Quellenliste](Checks/sources.csv) enthält die 37 verwendeten Mutopia-Notensätze unter CC0. Die App erzeugt den Ton aus den Notendaten auf dem iPhone. Einige Aufgaben verwenden gezielt abgewandelte Töne oder kurze Auslassungen. In Explore hörst du den vollständigen jeweiligen Notensatz.
- Historische Vorlagen für die Werke von J. S. Bach sind die Inventionen und Sinfonien von 1723 (Staatsbibliothek zu Berlin, Mus.ms. Bach P 610), [Das Wohltemperierte Klavier I von 1722](https://blog.staatsbibliothek-berlin.de/de/was-unmuth-und-lange-weile-hervorbringen), [Die Kunst der Fuge von 1751](https://imslp.org/wiki/Die_Kunst_der_Fuge%2C_BWV_1080_%28Bach%2C_Johann_Sebastian%29) und die [Choräle bei Breitkopf, Leipzig 1784, Nr. 1 und 2](https://commons.wikimedia.org/wiki/File:Breitkopf_1784.jpg).
- Schlüssel und Versetzungszeichen aus Bravura von Steinberg. Der [Lizenztext](HearEveryVoice/Resources/Bravura-OFL.txt) liegt bei und ist in der App über das Info-Symbol zugänglich.
